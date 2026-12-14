# CloudTask Pro — SaaS Revenue & Customer Churn Analysis

An end-to-end portfolio project analysing SaaS revenue performance, customer churn, retention cohorts, customer value and customer risk using **MySQL 8.0+** and **Tableau Public**.

> **Tableau Public dashboard:** [Add your published workbook URL here]

## Business objective
Understand how recurring revenue changes over time, which customer segments experience higher churn, how retention differs by signup cohort, and which active customers may need proactive retention attention.

## Project workflow
1. Inspect and validate the source datasets.
2. Perform data quality checks and exploratory analysis in MySQL.
3. Analyse customer segments, churn drivers, MRR, customer lifetime value, CAC, cohort retention and customer risk.
4. Build three interactive Tableau dashboards.
5. Translate findings into business observations and recommendations, while documenting metric limitations.

## Tools
- MySQL 8.0+ — data validation, transformation, analysis, CTEs, joins, window functions and cohort analysis.
- Tableau Public — interactive dashboards, calculated fields, filters and visual analysis.
- Excel/CSV — source data inspection.

## Repository structure
```text
CloudTask-Pro-GitHub-Repository/
├── data/
│   ├── subscriptions.csv
│   ├── monthly_revenue.csv
│   └── cohort_retention.csv
├── sql/
│   └── CloudTask_Pro_Analysis.sql
├── tableau/
│   └── CloudTask_Pro_Final_Dashboard.twbx
└── documentation/
    ├── Executive_Summary.pdf
    └── Project_Documentation.pdf
```

## Dashboards
### 1. Executive Revenue Overview
Tracks monthly recurring revenue (MRR), active customers, new customers, churned customers, monthly churn rate and average revenue per customer (ARPC).

### 2. Customer Churn & Retention
Compares cumulative churn across subscription plans, billing cycles, company sizes, acquisition channels and industries, and examines recorded churn reasons.

### 3. Customer Value & Risk
Explores revenue-based customer lifetime value (CLV), directional CLV:CAC comparisons, cohort retention, active-customer risk segments and estimated monthly revenue associated with high-risk customers.

## Selected findings
- The subscription-level dataset contains **600 customers**: 313 marked churned and 287 marked active.
- Overall cumulative churn status is **52.17%** (313/600). This is not the monthly churn rate.
- Starter plan cumulative churn is **70.51%**, compared with **22.00%** for Enterprise.
- Monthly billing cumulative churn is **60.51%**, compared with **40.32%** for annual billing.
- The active-customer risk model flags **34 high-risk customers** (11.85% of the 287 active customer records).
- Estimated monthly revenue associated with those high-risk customers is **$30,617.57**. This is exposure, not a forecast of certain revenue loss.
- December 2025 MRR in the monthly summary is **$292,628.61**.

## Data quality and analytical caveats
The project deliberately documents data limitations rather than hiding them:
- The subscription file has 287 active customer records, while the December 2025 monthly summary reports 281 active customers — a six-customer discrepancy.
- Monthly customer movement does not consistently reconcile using opening customers + new customers − churned customers = ending customers.
- The provided monthly churn-rate field appears to use churned customers divided by ending active customers in most months. Confirm the source definition before comparing it with a conventional opening-base churn rate.
- The 52.17% cumulative churn figure is calculated from customer-level churn status, not from monthly churn rates.
- CLV is revenue-based, not gross-profit-based.
- CAC is company-wide, not plan-specific; plan-level CLV:CAC comparisons are directional, not profitability conclusions.
- Revenue associated with currently high-risk customers is an estimate of exposure, not guaranteed future churn.
- The customer risk score is a heuristic, not a validated predictive model.
- Cohort month 0 represents retention at the end of the signup month; newer cohorts have fewer observable months.

## How to run the SQL analysis
1. Install MySQL 8.0 or later and open MySQL Workbench.
2. Create/select a schema for the project.
3. Import the CSV files into tables named `subscriptions` and `monthly_revenue` (use the column names in the CSV headers).
4. Run `sql/CloudTask_Pro_Analysis.sql` section by section.
5. The cohort analysis section creates the cohort retention output used in Tableau. The included `data/cohort_retention.csv` is the exported cohort result used by the dashboard.

## Portfolio presentation
When sharing this project, lead with the business problem, then explain the data validation, key metrics, three dashboards, major findings and limitations. Avoid presenting directional ratios or heuristic risk scores as definitive profitability or prediction claims.

## Author
**Karthik Gadigela**  
Aspiring Data Analyst | SQL | Tableau | Business Analysis
