DROP TABLE IF EXISTS Employment_Data_Raw;

-- Create table with ALL columns as VARCHAR
CREATE TABLE Employment_Data_Raw (
    Date VARCHAR(50),
    Sex VARCHAR(50),
    State VARCHAR(200),
    Industry_ANZSIC VARCHAR(800),
    FT_Employment_000 VARCHAR(50),
    PT_Employment_000 VARCHAR(50),
    FT_Hours_000 VARCHAR(50),
    PT_Hours_000 VARCHAR(50)
);

BULK INSERT Employment_Data_Raw
FROM 'C:\SQLData\EQ06_Clean.txt'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = '\t',
    ROWTERMINATOR = '\n',
    TABLOCK
);

-- Check results
SELECT COUNT(*) AS TotalRows FROM Employment_Data_Raw;
SELECT TOP 100 * FROM Employment_Data_Raw WHERE Date LIKE '%2000';

DROP TABLE IF EXISTS Dim_Industry;

CREATE TABLE DIM_Industry (
    Industry_ID INT IDENTITY(1, 1) PRIMARY KEY,
    Industry_Code VARCHAR(10),
    Industry_Name VARCHAR(500),
    Industry_Full VARCHAR(800), -- original combined text
    CONSTRAINT UQ_Industry_Code UNIQUE (Industry_Code)
);

INSERT INTO DIM_Industry (Industry_Code, Industry_Name, Industry_Full)
SELECT DISTINCT 
    -- Extract code (everything before first space)
    LEFT(Industry_ANZSIC, CHARINDEX(' ', Industry_ANZSIC) - 1) AS Industry_Code,
    -- Extract name (everything after first space)
    LTRIM(SUBSTRING(Industry_ANZSIC, CHARINDEX(' ', Industry_ANZSIC) + 1, LEN(Industry_ANZSIC))) AS Industry_Name,
    -- Keep original
    Industry_ANZSIC AS Industry_Full
FROM Employment_Data_Raw
WHERE Industry_ANZSIC IS NOT NULL
    AND Industry_ANZSIC != ''
    AND CHARINDEX(' ', Industry_ANZSIC) > 0;

SELECT COUNT(*) AS Total_Industries FROM Dim_Industry;
SELECT TOP 10 * FROM Dim_Industry ORDER BY Industry_Code;


-- ============================================
-- Create State Dimension Table
-- ============================================
DROP TABLE IF EXISTS Dim_State;

CREATE TABLE Dim_State (
    State_ID INT IDENTITY(1,1) PRIMARY KEY,
    State_Abbrev VARCHAR(10) NOT NULL,
    State_Name VARCHAR(100) NOT NULL,
    CONSTRAINT UQ_State_Abbrev UNIQUE (State_Abbrev),
    CONSTRAINT UQ_State_Name UNIQUE (State_Name),
);

INSERT INTO Dim_State (State_Abbrev, State_Name)
SELECT DISTINCT 
    CASE
        WHEN State = 'New South Wales' THEN 'NSW'
        WHEN State = 'Victoria' THEN 'VIC'
        WHEN State = 'Queensland' THEN 'QLD'
        WHEN State = 'South Australia' THEN 'SA'
        WHEN State = 'Western Australia' THEN 'WA'
        WHEN State = 'Tasmania' THEN 'TAS'
        WHEN State = 'Northern Territory' THEN 'NT'
        WHEN State = 'Australian Capital Territory' THEN 'ACT'
        WHEN State = 'Australia' THEN 'AUS'
        ELSE State -- Fallback
    END AS State_Abbrev,
    State AS State_Name
FROM Employment_Data_Raw
WHERE State IS NOT NULL AND State != '';

SELECT * FROM Dim_State ORDER BY State_Abbrev;


-- ============================================
-- Create Date Dimension Table
-- ============================================
DROP TABLE IF EXISTS Dim_Date;

CREATE TABLE Dim_Date (
    Date_ID INT PRIMARY KEY,
    Date DATE NOT NULL,
    Year INT NOT NULL,
    Quarter INT NOT NULL,
    Quarter_Name VARCHAR(10) NOT NULL,
    Year_Quarter VARCHAR(10) NOT NULL,
    Month INT NOT NULL,
    Month_Name VARCHAR(20) NOT NULL,
    CONSTRAINT UQ_Full_Date UNIQUE (Date)
);

INSERT INTO Dim_Date (Date_ID, Date, Year, Quarter, Quarter_Name, Year_Quarter, Month, Month_Name)
SELECT DISTINCT
    CAST(FORMAT(CAST(Date AS Date), 'yyyyMMdd') AS INT) AS Date_ID,
    CAST(Date AS DATE) AS Date,
    YEAR(CAST(Date AS DATE)) AS Year,
    DATEPART(QUARTER, CAST(Date AS DATE)) AS Quarter,
    'Q' + CAST(DATEPART(QUARTER, CAST(Date AS DATE)) AS VARCHAR(1)) AS Quarter_Name,
    CAST(YEAR(CAST(Date AS DATE)) AS VARCHAR(4)) + ' Q' 
        + CAST(DATEPART(QUARTER, CAST(Date AS DATE)) AS VARCHAR(1)) AS Year_Quarter,
    MONTH(CAST(Date AS DATE)) AS Month,
    DATENAME(MONTH, CAST(Date AS DATE)) AS Month_Name
FROM Employment_Data_Raw
WHERE Date IS NOT NULL AND ISDATE(Date) = 1
ORDER BY Date;


SELECT TOP 20 * FROM Dim_Date ORDER BY Date DESC;

-- Date range
SELECT 
    MIN(Date) AS Earliest_Date,
    MAX(Date) AS Latest_Date,
    COUNT(*) AS Total_Quarters
FROM Dim_Date;


-- ============================================
-- Create Sex Dimension Table
-- ============================================
DROP TABLE IF EXISTS Dim_Sex;

CREATE TABLE Dim_Sex (
    Sex_ID INT IDENTITY(1,1) PRIMARY KEY,
    Sex VARCHAR(20) NOT NULL,
    CONSTRAINT UQ_Sex UNIQUE (Sex)
);

INSERT INTO Dim_Sex (Sex)
VALUES 
    ('Males'),
    ('Females');

SELECT * FROM Dim_Sex;

-- ============================================
-- Create Employment Fact Table
-- ============================================

DROP TABLE IF EXISTS Employment_Data;

CREATE TABLE Employment_Data  (
    Employment_ID  INT IDENTITY(1,1) PRIMARY KEY,

    Date_ID INT NOT NULL,
    State_ID INT NOT NULL,
    Industry_ID INT NOT NULL,
    Sex_ID INT NOT NULL,

    FT_Employment DECIMAL(18,3) NULL,
    PT_Employment DECIMAL(18,3) NULL,
    FT_Hours DECIMAL(18,3) NULL,
    PT_Hours DECIMAL(18,3) NULL,

    Total_Employment AS (FT_Employment + PT_Employment) PERSISTED,
    -- PT_Percentage AS (PT_Employment / NULLIF(FT_Employment + PT_Employment, 0) * 100) PERSISTED,
    Created_Date DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (Date_ID) REFERENCES Dim_Date(Date_ID),
    FOREIGN KEY (State_ID) REFERENCES Dim_State(State_ID),
    FOREIGN KEY (Industry_ID) REFERENCES Dim_Industry(Industry_ID)
);


INSERT INTO Employment_Data (
    Date_ID, 
    State_ID, 
    Industry_ID,
    Sex_ID,
    FT_Employment,
    PT_Employment,
    FT_Hours,
    PT_Hours
)
SELECT 
    dd.Date_ID,
    ds.State_ID,
    di.Industry_ID,
    dg.Sex_ID,

    TRY_CONVERT(DECIMAL(18,6), LTRIM(RTRIM(r.FT_Employment_000))) * 1000,
    TRY_CONVERT(DECIMAL(18,6), LTRIM(RTRIM(r.PT_Employment_000))) * 1000,
    TRY_CONVERT(DECIMAL(18,6), LTRIM(RTRIM(r.FT_Hours_000))) * 1000,
    TRY_CONVERT(DECIMAL(18,6), LTRIM(RTRIM(r.PT_Hours_000))) * 1000

FROM Employment_Data_Raw r
INNER JOIN Dim_Date dd ON CAST(r.Date AS DATE) = dd.Date
INNER JOIN Dim_State ds ON r.State = ds.State_Name
INNER JOIN Dim_Industry di ON r.Industry_ANZSIC = di.Industry_Full
INNER JOIN Dim_Sex dg ON r.Sex = dg.Sex
WHERE r.Date IS NOT NULL AND ISDATE(r.Date) = 1;

-- Check record counts
SELECT 'Raw Data' AS Source, COUNT(*) AS Records FROM Employment_Data_Raw
UNION ALL
SELECT 'Fact Table', COUNT(*) FROM Employment_Data
UNION ALL
SELECT 'Dim_Date', COUNT(*) FROM Dim_Date
UNION ALL
SELECT 'Dim_State', COUNT(*) FROM Dim_State
UNION ALL
SELECT 'Dim_Industry', COUNT(*) FROM Dim_Industry
UNION ALL
SELECT 'Dim_Sex', COUNT(*) FROM Dim_Sex;

-- Sample joined query
SELECT TOP 10
    dd.Date,
    dg.Sex,
    dd.Year_Quarter,
    ds.State_Abbrev,
    ds.State_Name,
    di.Industry_Code,
    di.Industry_Name,
    e.FT_Employment,
    e.PT_Employment,
    e.Total_Employment
FROM Employment_Data e
INNER JOIN Dim_Date dd ON e.Date_ID = dd.Date_ID
INNER JOIN Dim_State ds ON e.State_ID = ds.State_ID
INNER JOIN Dim_Industry di ON e.Industry_ID = di.Industry_ID
INNER JOIN Dim_Sex dg ON e.Sex_ID = dg.Sex_ID
ORDER BY dd.Date DESC, ds.State_Abbrev, di.Industry_Code;

SELECT TOP 10 * FROM Employment_Data_Raw 
WHERE Industry_ANZSIC LIKE '729%'
    AND Date = '11/1/2025'
ORDER BY Date DESC, State, Industry_ANZSIC;

-- =======================================
--  Add Division Columns to Dim_Industry
-- =======================================
ALTER TABLE Dim_Industry
ADD Division_Code VARCHAR(5),
    Division_Name VARCHAR(200);

UPDATE Dim_Industry
SET Division_Code =
    CASE
        -- Letter-based code (A00, B00, C00, ... )
        WHEN Industry_Code Like '[A-Z]%' THEN LEFT(Industry_Code, 1)
        -- Numeric codes: convert to integer
        ELSE
            CASE
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 10 AND 59 THEN 'A'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 60 AND 109 THEN 'B'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 110 AND 259 THEN 'C'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 260 AND 299 THEN 'D'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 300 AND 329 THEN 'E'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 330 AND 380 THEN 'F'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 390 AND 439 THEN 'G'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 440 AND 459 THEN 'H'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 460 AND 530 THEN 'I'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 540 AND 609 THEN 'J'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 620 AND 649 THEN 'K'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 660 AND 679 THEN 'L'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 690 AND 700 THEN 'M'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 720 AND 739 THEN 'N'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 750 AND 779 THEN 'O'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 800 AND 822 THEN 'P'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 840 AND 879 THEN 'Q'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 890 AND 920 THEN 'R'
                WHEN TRY_CONVERT(INT, Industry_Code) BETWEEN 940 AND 960 THEN 'S' -- others
            END
    END;

UPDATE Dim_Industry
SET Division_Name =
    CASE Division_Code
        WHEN 'A' THEN 'Agriculture, Forestry and Fishing'
        WHEN 'B' THEN 'Mining'
        WHEN 'C' THEN 'Manufacturing'
        WHEN 'D' THEN 'Electricity, Gas, Water and Waste Services'
        WHEN 'E' THEN 'Construction'
        WHEN 'F' THEN 'Wholesale Trade'
        WHEN 'G' THEN 'Retail Trade'
        WHEN 'H' THEN 'Accommodation and Food Services'
        WHEN 'I' THEN 'Transport, Postal and Warehousing'
        WHEN 'J' THEN 'Information Media and Telecommunications'
        WHEN 'K' THEN 'Financial and Insurance Services'
        WHEN 'L' THEN 'Rental, Hiring and Real Estate Services'
        WHEN 'M' THEN 'Professional, Scientific and Technical Services'
        WHEN 'N' THEN 'Administrative and Support Services'
        WHEN 'O' THEN 'Public Administration and Safety'
        WHEN 'P' THEN 'Education and Training'
        WHEN 'Q' THEN 'Health Care and Social Assistance'
        WHEN 'R' THEN 'Arts and Recreation Services'
        WHEN 'S' THEN 'Other Services'
    END;


SELECT * FROM DIM_Industry ORDER BY Industry_Code;

