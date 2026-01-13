# ACT Employment Analysis Project

A data analytics pipeline analyzing Australian Capital Territory employment trends (2020-2025) using SQL Server, Power BI, and statistical analysis to inform workforce policy decisions.


## Overview

This project transforms Australian Bureau of Statistics (ABS) Labour Force Survey data into actionable insights about ACT employment patterns, focusing on gender equity and economic resilience.

**Key Findings:**
- **Gender Disparity:** Women comprise 51% of total employment but 63.4% of part-time workers
- **Economic Concentration:** Top 10 industries account for 45% of employment
- **Government Dependency:** 40% of workforce is government-related
- **Recent Instability:** Employment declined 1.32% YoY; Public Admin contracted 10%


## Architecture

```
Raw ABS Data (EQ06.xlsx)
    ↓
SQL Server Star Schema
    ↓
Power BI Dashboard
    ↓
Policy Analysis Report
```

### **Data Model (Star Schema)**

![Data Model](./images/star_schema_model.png)

*Power BI Model View showing relationships between fact and dimension tables*

**Tables:**
- **Fact Table:** `Employment_Data` (500K+ records)
  - FT/PT employment, FT/PT hours, computed totals
- **Dimensions:** 
  - `Dim_Date` (165 quarters, 1984-2025)
  - `Dim_State` (9 states/territories)
  - `Dim_Industry` (280+ industries, 19 ANZSIC divisions A-S)
  - `Dim_Sex` (Males, Females)


## Data Source

**Source:** Australian Bureau of Statistics (ABS)  
**Dataset:** Labour Force Survey, Table EQ06  
**Coverage:** November 1984 - November 2025  
**Analysis Period:** Q1 2020 - Q4 2025  
**Geographic Focus:** Australian Capital Territory  

**Data Fields:**
- Date (quarterly), Sex (Males/Females), State/Territory
- Industry (ANZSIC classification - 19 divisions A-S)
- Employment: Full-time ('000), Part-time ('000)
- Hours Worked: Full-time ('000), Part-time ('000)


## Key Insights

### **1. Gender Equity Challenge**

**Finding:** Women over-represented in part-time work and lower-paid sectors
- 63.4% of PT workers are female (vs 51% total employment)
- Female PT prevalence declined 38% → 30% but gap persists (2× male rate)
- Healthcare: 71% female total → 84% female PT (+13pp amplification)
- Care economy (healthcare + education) employs 31% of female workers

**Policy Questions:**
- How can PT work quality ensure career progression and income security?
- What interventions address occupational segregation?
- What structural supports (childcare, eldercare) enable equitable work-life balance?

### **2. Economic Resilience Challenge**

**Finding:** Extreme concentration creates sector-specific vulnerabilities
- Top 10 industries = 45% employment, Government = 40%
- Recent instability: Total -1.32%, Public Admin -10%, Hospitality -6.1%
- Construction PT: CV 0.34 (extreme volatility), +39% one year

**Policy Questions:**
- How to diversify while leveraging public sector strengths?
- What early warning systems detect employment instability?
- How to coordinate infrastructure projects to smooth construction cycles?


## Power BI Dashboard

### **Power BI Filters**

- **State:** ACT (filter out other states)
- **Date Range:** 2020-2025 (core analysis period)
- **Gender:** Males/Females/Total
- **Industry Division:** Select specific sectors
 
![Dashboard](./images/0.png)
![Dashboard](./images/4.png)
![Dashboard](./images/5.png)
![Dashboard](./images/6.png)

## Analytical Report

**Contents:**
1. Introduction & Data Source
2. Employment Overview (Q4 2025 metrics)
3. Trends Over Time (2020-2025)
4. Industry-Level Analysis (concentration, PT distribution)
5. Gender Composition (segregation patterns)
6. Employment Stability (CV analysis, volatility)
7. **Policy Implications** (gender equity, economic resilience)
8. Conclusion (key findings, forward-looking)


## Citation

```
Australian Bureau of Statistics (2025). Labour Force, Australia, Detailed, Quarterly. 
Table EQ06: Employed persons by Industry group of main job (ANZSIC), Sex, State and Territory. 
Cat. No. 6291.0.55.003. Retrieved from https://www.abs.gov.au

Licensed under Creative Commons Attribution 4.0 International (CC BY 4.0)
© Commonwealth of Australia
```
