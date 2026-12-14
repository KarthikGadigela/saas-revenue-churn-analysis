/*
===============================================================================
CLOUDTASK PRO | SAAS REVENUE & CUSTOMER CHURN ANALYSIS
Complete MySQL 8.0+ project script
===============================================================================

Tables expected:
  subscriptions
  monthly_revenue

Suggested workflow:
  1. Select the correct schema in MySQL Workbench.
  2. Confirm the table and column names match the project dataset.
  3. Run each numbered section independently.
  4. Save result grids / record findings for the final portfolio report.

Data assumptions:
  - subscriptions: one row per customer.
  - monthly_revenue: one row per month.
  - churned values are 'Yes' and 'No'.
  - analysis observation cutoff used in this project: 2025-12-31.
  - MySQL 8.0+ is required for CTEs and window functions.

Metric cautions:
  - Overall subscription-table churn is cumulative churn among records, not
    monthly churn.
  - Revenue summed for churned customers is estimated churned revenue exposure,
    not verified MRR immediately before cancellation.
  - CLV is revenue-based, not gross-profit CLV.
  - CAC is company-wide, not plan-specific.
  - Available fields do not support true GRR / NRR.
  - Risk score is a rule-based heuristic, not a validated prediction model.
===============================================================================
*/

-- ============================================================================
-- 0. INITIAL VALIDATION / TABLE STRUCTURE
-- ============================================================================
SHOW TABLES;
DESCRIBE subscriptions;
DESCRIBE monthly_revenue;

SELECT COUNT(*) AS subscription_records FROM subscriptions;
SELECT COUNT(*) AS monthly_revenue_records FROM monthly_revenue;

-- ============================================================================
-- 1. DATA EXPLORATION
-- Business question: What data do we have and what period does it cover?
-- ============================================================================
SELECT * FROM subscriptions LIMIT 10;
SELECT * FROM monthly_revenue ORDER BY `month` LIMIT 10;

SELECT DISTINCT plan FROM subscriptions ORDER BY plan;
SELECT DISTINCT billing_cycle FROM subscriptions ORDER BY billing_cycle;
SELECT DISTINCT churn_reason FROM subscriptions ORDER BY churn_reason;
SELECT DISTINCT industry FROM subscriptions ORDER BY industry;
SELECT DISTINCT company_size FROM subscriptions ORDER BY company_size;
SELECT DISTINCT acquisition_channel FROM subscriptions ORDER BY acquisition_channel;
SELECT DISTINCT region FROM subscriptions ORDER BY region;

SELECT
    MIN(signup_date) AS first_signup_date,
    MAX(signup_date) AS latest_signup_date,
    MIN(churn_date) AS first_churn_date,
    MAX(churn_date) AS latest_churn_date
FROM subscriptions;

SELECT
    MIN(`month`) AS first_month,
    MAX(`month`) AS latest_month,
    COUNT(*) AS monthly_records
FROM monthly_revenue;

-- ============================================================================
-- 2. DATA QUALITY ASSESSMENT
-- Business question: Are there duplicates, missing values or invalid records?
-- ============================================================================
-- Duplicate customer IDs (expected: no rows if one row per customer)
SELECT customer_id, COUNT(*) AS record_count
FROM subscriptions
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Missing customer IDs
SELECT *
FROM subscriptions
WHERE customer_id IS NULL;

-- Missing key fields
SELECT
    SUM(CASE WHEN plan IS NULL THEN 1 ELSE 0 END) AS missing_plan,
    SUM(CASE WHEN monthly_revenue IS NULL THEN 1 ELSE 0 END) AS missing_revenue,
    SUM(CASE WHEN signup_date IS NULL THEN 1 ELSE 0 END) AS missing_signup_date,
    SUM(CASE WHEN churned IS NULL THEN 1 ELSE 0 END) AS missing_churn_status,
    SUM(CASE WHEN billing_cycle IS NULL THEN 1 ELSE 0 END) AS missing_billing_cycle
FROM subscriptions;

-- Negative revenue values
SELECT *
FROM subscriptions
WHERE monthly_revenue < 0;

-- Churn-status / churn-date inconsistencies
SELECT *
FROM subscriptions
WHERE (churned = 'Yes' AND churn_date IS NULL)
   OR (churned = 'No' AND churn_date IS NOT NULL);

-- Churn before signup
SELECT *
FROM subscriptions
WHERE churn_date < signup_date;

-- Category values for consistency checks
SELECT DISTINCT churned FROM subscriptions;
SELECT DISTINCT plan FROM subscriptions;
SELECT DISTINCT billing_cycle FROM subscriptions;

-- Duplicate months in monthly summary (expected: no rows)
SELECT `month`, COUNT(*) AS record_count
FROM monthly_revenue
GROUP BY `month`
HAVING COUNT(*) > 1;

-- ============================================================================
-- 3. CUSTOMER BASE / SEGMENTATION
-- Business question: Who are the customers and how are they distributed?
-- ============================================================================
SELECT plan, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY plan
ORDER BY total_customers DESC;

SELECT billing_cycle, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY billing_cycle
ORDER BY total_customers DESC;

SELECT industry, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY industry
ORDER BY total_customers DESC;

SELECT company_size, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY company_size
ORDER BY total_customers DESC;

SELECT region, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY region
ORDER BY total_customers DESC;

-- ============================================================================
-- 4. OVERALL CUSTOMER CHURN
-- Business question: How many recorded customers have churned?
-- ============================================================================
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    SUM(CASE WHEN churned = 'No' THEN 1 ELSE 0 END) AS active_customers
FROM subscriptions;

SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS overall_cumulative_churn_rate_pct
FROM subscriptions;

SELECT
    ROUND(
        SUM(CASE WHEN churned = 'No' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS active_customer_percentage
FROM subscriptions;

-- ============================================================================
-- 5. CHURN BY PLAN
-- Business question: Which plans have higher churn rates / churn volumes?
-- ============================================================================
SELECT
    plan,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS churn_rate_pct
FROM subscriptions
GROUP BY plan
ORDER BY churn_rate_pct DESC;

SELECT plan, COUNT(*) AS churned_customers
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY plan
ORDER BY churned_customers DESC;

-- ============================================================================
-- 6. CHURN BY BILLING CYCLE
-- Business question: Do monthly and annual customers churn differently?
-- ============================================================================
SELECT
    billing_cycle,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS churn_rate_pct
FROM subscriptions
GROUP BY billing_cycle
ORDER BY churn_rate_pct DESC;

-- ============================================================================
-- 7. CHURN REASONS
-- Business question: Why are customers cancelling, and does it vary by plan?
-- ============================================================================
SELECT churn_reason, COUNT(*) AS churned_customers
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY churn_reason
ORDER BY churned_customers DESC;

SELECT
    churn_reason,
    COUNT(*) AS churned_customers,
    ROUND(
        COUNT(*) * 100.0 / NULLIF(SUM(COUNT(*)) OVER (), 0), 2
    ) AS churn_contribution_pct
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY churn_reason
ORDER BY churned_customers DESC;

SELECT
    plan,
    churn_reason,
    COUNT(*) AS churned_customers
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY plan, churn_reason
ORDER BY plan, churned_customers DESC;

-- ============================================================================
-- 8. CHURN BY COMPANY SIZE
-- Business question: Which company-size segments have higher churn?
-- ============================================================================
SELECT
    company_size,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS churn_rate_pct
FROM subscriptions
GROUP BY company_size
ORDER BY churn_rate_pct DESC;

-- ============================================================================
-- 9. ACQUISITION CHANNEL
-- Business question: Which channels acquire customers and how do they retain?
-- ============================================================================
SELECT acquisition_channel, COUNT(*) AS total_customers
FROM subscriptions
GROUP BY acquisition_channel
ORDER BY total_customers DESC;

SELECT
    acquisition_channel,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    ROUND(
        SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS churn_rate_pct
FROM subscriptions
GROUP BY acquisition_channel
ORDER BY churn_rate_pct DESC;

-- ============================================================================
-- 10. REVENUE ANALYSIS
-- Business question: Which plans / segments contribute the most revenue?
-- ============================================================================
SELECT SUM(monthly_revenue) AS total_subscription_revenue
FROM subscriptions;

SELECT ROUND(AVG(monthly_revenue), 2) AS avg_revenue_per_customer
FROM subscriptions;

SELECT
    plan,
    SUM(monthly_revenue) AS total_revenue,
    ROUND(AVG(monthly_revenue), 2) AS avg_revenue_per_customer
FROM subscriptions
GROUP BY plan
ORDER BY total_revenue DESC;

SELECT
    company_size,
    SUM(monthly_revenue) AS total_revenue
FROM subscriptions
GROUP BY company_size
ORDER BY total_revenue DESC;

-- ============================================================================
-- 11. MONTHLY RECURRING REVENUE (MRR)
-- Business question: How is recurring revenue changing month over month?
-- ============================================================================
SELECT
    `month`,
    total_mrr,
    total_active_customers
FROM monthly_revenue
ORDER BY `month`;

WITH mrr_analysis AS
(
    SELECT
        `month`,
        total_mrr,
        LAG(total_mrr) OVER (ORDER BY `month`) AS previous_month_mrr
    FROM monthly_revenue
)
SELECT
    `month`,
    total_mrr,
    previous_month_mrr,
    ROUND(total_mrr - previous_month_mrr, 2) AS mrr_change,
    ROUND(
        (total_mrr - previous_month_mrr) * 100.0
        / NULLIF(previous_month_mrr, 0), 2
    ) AS mrr_growth_pct
FROM mrr_analysis
ORDER BY `month`;

SELECT
    `month`,
    new_customers,
    churned_customers,
    new_customers - churned_customers AS net_customer_growth
FROM monthly_revenue
ORDER BY `month`;

SELECT `month`, avg_revenue_per_customer
FROM monthly_revenue
ORDER BY `month`;

-- ============================================================================
-- 12. MONTHLY CHURN TREND
-- Business question: When was churn highest?
-- ============================================================================
SELECT
    `month`,
    churned_customers,
    monthly_churn_rate_pct
FROM monthly_revenue
ORDER BY `month`;

SELECT
    `month`,
    churned_customers,
    monthly_churn_rate_pct
FROM monthly_revenue
ORDER BY monthly_churn_rate_pct DESC
LIMIT 10;

-- ============================================================================
-- 13. CUSTOMER LIFETIME
-- Business question: How long do customers stay with the company?
-- ============================================================================
SELECT
    ROUND(
        AVG(DATEDIFF(COALESCE(churn_date, '2025-12-31'), signup_date)), 2
    ) AS avg_customer_lifetime_days
FROM subscriptions;

SELECT
    plan,
    ROUND(
        AVG(DATEDIFF(COALESCE(churn_date, '2025-12-31'), signup_date)) / 30.44,
        2
    ) AS avg_lifetime_months
FROM subscriptions
GROUP BY plan
ORDER BY avg_lifetime_months DESC;

-- ============================================================================
-- 14. REVENUE CHURN EXPOSURE
-- Business question: How much revenue is associated with customers who churned?
-- CAUTION: Estimate only; not historical MRR at cancellation.
-- ============================================================================
SELECT
    COUNT(*) AS churned_customers,
    SUM(monthly_revenue) AS estimated_churned_revenue_exposure,
    ROUND(AVG(monthly_revenue), 2) AS avg_churned_customer_revenue
FROM subscriptions
WHERE churned = 'Yes';

SELECT
    plan,
    COUNT(*) AS churned_customers,
    SUM(monthly_revenue) AS estimated_revenue_exposure
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY plan
ORDER BY estimated_revenue_exposure DESC;

SELECT
    company_size,
    COUNT(*) AS churned_customers,
    SUM(monthly_revenue) AS estimated_revenue_exposure,
    ROUND(
        SUM(monthly_revenue) * 100.0
        / NULLIF(SUM(SUM(monthly_revenue)) OVER (), 0), 2
    ) AS revenue_exposure_contribution_pct
FROM subscriptions
WHERE churned = 'Yes'
GROUP BY company_size
ORDER BY estimated_revenue_exposure DESC;

SELECT
    customer_id,
    plan,
    company_size,
    monthly_revenue,
    churn_reason
FROM subscriptions
WHERE churned = 'Yes'
ORDER BY monthly_revenue DESC
LIMIT 10;

-- ============================================================================
-- 15. CLV VS CAC
-- Business question: Does estimated customer revenue compare favourably to CAC?
-- CLV is revenue-based; CAC is company-wide, not plan-specific.
-- ============================================================================
SELECT
    plan,
    ROUND(AVG(monthly_revenue), 2) AS avg_monthly_revenue,
    ROUND(
        AVG(DATEDIFF(COALESCE(churn_date, '2025-12-31'), signup_date)) / 30.44,
        2
    ) AS avg_lifetime_months,
    ROUND(
        AVG(monthly_revenue) *
        AVG(DATEDIFF(COALESCE(churn_date, '2025-12-31'), signup_date)) / 30.44,
        2
    ) AS estimated_revenue_based_clv
FROM subscriptions
GROUP BY plan
ORDER BY estimated_revenue_based_clv DESC;

SELECT
    ROUND(AVG(customer_acquisition_cost), 2) AS average_company_cac,
    ROUND(MIN(customer_acquisition_cost), 2) AS minimum_monthly_cac,
    ROUND(MAX(customer_acquisition_cost), 2) AS maximum_monthly_cac
FROM monthly_revenue
WHERE customer_acquisition_cost IS NOT NULL;

WITH customer_lifetime AS
(
    SELECT
        plan,
        AVG(monthly_revenue) AS avg_monthly_revenue,
        AVG(
            DATEDIFF(COALESCE(churn_date, '2025-12-31'), signup_date)
        ) / 30.44 AS avg_lifetime_months
    FROM subscriptions
    GROUP BY plan
),
plan_clv AS
(
    SELECT
        plan,
        avg_monthly_revenue,
        avg_lifetime_months,
        avg_monthly_revenue * avg_lifetime_months AS estimated_clv
    FROM customer_lifetime
),
company_cac AS
(
    SELECT AVG(customer_acquisition_cost) AS average_cac
    FROM monthly_revenue
    WHERE customer_acquisition_cost IS NOT NULL
)
SELECT
    p.plan,
    ROUND(p.avg_monthly_revenue, 2) AS avg_monthly_revenue,
    ROUND(p.avg_lifetime_months, 2) AS avg_lifetime_months,
    ROUND(p.estimated_clv, 2) AS estimated_clv,
    ROUND(c.average_cac, 2) AS company_average_cac,
    ROUND(p.estimated_clv / NULLIF(c.average_cac, 0), 2) AS clv_cac_ratio
FROM plan_clv p
CROSS JOIN company_cac c
ORDER BY clv_cac_ratio DESC;

-- ============================================================================
-- 16. COHORT ANALYSIS
-- Business question: How does customer retention evolve by signup cohort?
-- The month 0 observation is the end of the signup calendar month.
-- ============================================================================
SELECT
    DATE_FORMAT(signup_date, '%Y-%m') AS cohort_month,
    COUNT(*) AS acquired_customers
FROM subscriptions
GROUP BY DATE_FORMAT(signup_date, '%Y-%m')
ORDER BY cohort_month;

WITH RECURSIVE month_numbers AS
(
    SELECT 0 AS month_number
    UNION ALL
    SELECT month_number + 1
    FROM month_numbers
    WHERE month_number < 47
),
cohorts AS
(
    SELECT
        DATE_FORMAT(signup_date, '%Y-%m-01') AS cohort_month,
        COUNT(*) AS cohort_size
    FROM subscriptions
    GROUP BY DATE_FORMAT(signup_date, '%Y-%m-01')
),
cohort_activity AS
(
    SELECT
        c.cohort_month,
        c.cohort_size,
        m.month_number,
        LAST_DAY(
            DATE_ADD(c.cohort_month, INTERVAL m.month_number MONTH)
        ) AS observation_month_end
    FROM cohorts c
    CROSS JOIN month_numbers m
    WHERE LAST_DAY(
        DATE_ADD(c.cohort_month, INTERVAL m.month_number MONTH)
    ) <= '2025-12-31'
)
SELECT
    ca.cohort_month,
    ca.month_number,
    ca.cohort_size,
    COUNT(s.customer_id) AS retained_customers,
    ROUND(
        COUNT(s.customer_id) * 100.0 / NULLIF(ca.cohort_size, 0), 2
    ) AS retention_rate_pct
FROM cohort_activity ca
LEFT JOIN subscriptions s
    ON DATE_FORMAT(s.signup_date, '%Y-%m-01') = ca.cohort_month
   AND (s.churn_date IS NULL OR s.churn_date > ca.observation_month_end)
GROUP BY ca.cohort_month, ca.month_number, ca.cohort_size
ORDER BY ca.cohort_month, ca.month_number;

SELECT
    DATE_FORMAT(signup_date, '%Y-%m') AS cohort_month,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN churned = 'No' THEN 1 ELSE 0 END) AS active_customers,
    ROUND(
        SUM(CASE WHEN churned = 'No' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2
    ) AS current_retention_pct
FROM subscriptions
GROUP BY DATE_FORMAT(signup_date, '%Y-%m')
ORDER BY cohort_month;

-- ============================================================================
-- 17. REVENUE RETENTION / MRR MOVEMENT
-- Business question: Is MRR growing, flat or declining?
-- These are MRR trend metrics, not GRR or NRR.
-- ============================================================================
SELECT
    `month`,
    total_active_customers,
    new_customers,
    churned_customers,
    total_mrr,
    avg_revenue_per_customer
FROM monthly_revenue
ORDER BY `month`;

WITH monthly_mrr AS
(
    SELECT
        `month`,
        total_mrr,
        LAG(total_mrr) OVER (ORDER BY `month`) AS previous_month_mrr
    FROM monthly_revenue
)
SELECT
    `month`,
    total_mrr,
    previous_month_mrr,
    ROUND(total_mrr - previous_month_mrr, 2) AS mrr_change,
    ROUND(
        (total_mrr - previous_month_mrr) * 100.0
        / NULLIF(previous_month_mrr, 0), 2
    ) AS mrr_growth_pct
FROM monthly_mrr
ORDER BY `month`;

SELECT
    `month`,
    total_mrr,
    ROUND(
        AVG(total_mrr) OVER (
            ORDER BY `month`
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    ) AS three_month_rolling_avg_mrr
FROM monthly_revenue
ORDER BY `month`;

WITH revenue_growth AS
(
    SELECT
        `month`,
        total_mrr,
        LAG(total_mrr) OVER (ORDER BY `month`) AS previous_month_mrr
    FROM monthly_revenue
)
SELECT
    `month`,
    total_mrr,
    previous_month_mrr,
    CASE
        WHEN previous_month_mrr IS NULL THEN 'First Month'
        WHEN total_mrr > previous_month_mrr THEN 'Growing'
        WHEN total_mrr < previous_month_mrr THEN 'Declining'
        ELSE 'No Change'
    END AS revenue_status
FROM revenue_growth
ORDER BY `month`;

-- ============================================================================
-- 18. CUSTOMER HEALTH / FEATURE USAGE
-- Business question: Are engagement, satisfaction and support related to churn?
-- These are descriptive associations, not proof of causation.
-- ============================================================================
SELECT
    churned,
    ROUND(AVG(feature_usage_pct), 2) AS avg_feature_usage_pct,
    COUNT(*) AS customer_count
FROM subscriptions
GROUP BY churned;

SELECT
    churned,
    ROUND(AVG(nps_score), 2) AS avg_nps_score,
    COUNT(*) AS customer_count
FROM subscriptions
GROUP BY churned;

SELECT
    churned,
    ROUND(AVG(support_tickets_12mo), 2) AS avg_support_tickets,
    COUNT(*) AS customer_count
FROM subscriptions
GROUP BY churned;

SELECT
    CASE
        WHEN feature_usage_pct < 30 THEN 'Low Usage'
        WHEN feature_usage_pct < 70 THEN 'Medium Usage'
        ELSE 'High Usage'
    END AS usage_category,
    COUNT(*) AS customer_count
FROM subscriptions
GROUP BY usage_category
ORDER BY customer_count DESC;

-- ============================================================================
-- 19. CUSTOMER RISK SCORING
-- Business question: Which currently active customers show risk indicators?
-- Rule-based heuristic only; not a validated predictive model.
-- ============================================================================
SELECT
    customer_id,
    plan,
    company_size,
    monthly_revenue,
    feature_usage_pct,
    nps_score,
    support_tickets_12mo,
    billing_cycle,
    DATEDIFF('2025-12-31', signup_date) AS customer_tenure_days,
    (
        CASE WHEN feature_usage_pct < 30 THEN 2 ELSE 0 END
        + CASE WHEN nps_score <= 4 THEN 2 ELSE 0 END
        + CASE WHEN support_tickets_12mo > 10 THEN 1 ELSE 0 END
        + CASE WHEN billing_cycle = 'Monthly' THEN 1 ELSE 0 END
        + CASE
            WHEN DATEDIFF('2025-12-31', signup_date) < 90 THEN 1 ELSE 0
          END
    ) AS risk_score
FROM subscriptions
WHERE churned = 'No'
ORDER BY risk_score DESC;

WITH customer_risk AS
(
    SELECT
        customer_id,
        plan,
        monthly_revenue,
        (
            CASE WHEN feature_usage_pct < 30 THEN 2 ELSE 0 END
            + CASE WHEN nps_score <= 4 THEN 2 ELSE 0 END
            + CASE WHEN support_tickets_12mo > 10 THEN 1 ELSE 0 END
            + CASE WHEN billing_cycle = 'Monthly' THEN 1 ELSE 0 END
            + CASE
                WHEN DATEDIFF('2025-12-31', signup_date) < 90 THEN 1 ELSE 0
              END
        ) AS risk_score
    FROM subscriptions
    WHERE churned = 'No'
)
SELECT
    customer_id,
    plan,
    monthly_revenue,
    risk_score,
    CASE
        WHEN risk_score >= 4 THEN 'High Risk'
        WHEN risk_score >= 2 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_category
FROM customer_risk
ORDER BY risk_score DESC;

WITH customer_risk AS
(
    SELECT
        customer_id,
        (
            CASE WHEN feature_usage_pct < 30 THEN 2 ELSE 0 END
            + CASE WHEN nps_score <= 4 THEN 2 ELSE 0 END
            + CASE WHEN support_tickets_12mo > 10 THEN 1 ELSE 0 END
            + CASE WHEN billing_cycle = 'Monthly' THEN 1 ELSE 0 END
            + CASE
                WHEN DATEDIFF('2025-12-31', signup_date) < 90 THEN 1 ELSE 0
              END
        ) AS risk_score
    FROM subscriptions
    WHERE churned = 'No'
)
SELECT
    CASE
        WHEN risk_score >= 4 THEN 'High Risk'
        WHEN risk_score >= 2 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_category,
    COUNT(*) AS customer_count
FROM customer_risk
GROUP BY risk_category
ORDER BY customer_count DESC;

WITH customer_risk AS
(
    SELECT
        customer_id,
        plan,
        monthly_revenue,
        (
            CASE WHEN feature_usage_pct < 30 THEN 2 ELSE 0 END
            + CASE WHEN nps_score <= 4 THEN 2 ELSE 0 END
            + CASE WHEN support_tickets_12mo > 10 THEN 1 ELSE 0 END
            + CASE WHEN billing_cycle = 'Monthly' THEN 1 ELSE 0 END
            + CASE
                WHEN DATEDIFF('2025-12-31', signup_date) < 90 THEN 1 ELSE 0
              END
        ) AS risk_score
    FROM subscriptions
    WHERE churned = 'No'
)
SELECT
    plan,
    COUNT(*) AS high_risk_customers,
    ROUND(SUM(monthly_revenue), 2) AS estimated_monthly_revenue_at_risk
FROM customer_risk
WHERE risk_score >= 4
GROUP BY plan
ORDER BY estimated_monthly_revenue_at_risk DESC;

-- ============================================================================
-- 20. ADVANCED SQL CHALLENGES
-- Business question: Can we rank segments, identify top customers and flag spikes?
-- ============================================================================
SELECT
    plan,
    SUM(monthly_revenue) AS total_revenue,
    RANK() OVER (ORDER BY SUM(monthly_revenue) DESC) AS revenue_rank
FROM subscriptions
GROUP BY plan;

SELECT
    acquisition_channel,
    COUNT(*) AS acquired_customers,
    DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS acquisition_rank
FROM subscriptions
GROUP BY acquisition_channel;

WITH ranked_customers AS
(
    SELECT
        customer_id,
        plan,
        monthly_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY plan
            ORDER BY monthly_revenue DESC
        ) AS customer_rank
    FROM subscriptions
)
SELECT customer_id, plan, monthly_revenue
FROM ranked_customers
WHERE customer_rank = 1;

SELECT
    `month`,
    new_customers,
    churned_customers,
    new_customers - churned_customers AS net_customer_growth,
    SUM(new_customers - churned_customers) OVER (
        ORDER BY `month`
    ) AS cumulative_net_growth
FROM monthly_revenue
ORDER BY `month`;

WITH churn_analysis AS
(
    SELECT
        `month`,
        monthly_churn_rate_pct,
        AVG(monthly_churn_rate_pct) OVER () AS avg_churn_rate,
        STDDEV_POP(monthly_churn_rate_pct) OVER () AS churn_stddev
    FROM monthly_revenue
)
SELECT
    `month`,
    monthly_churn_rate_pct,
    ROUND(avg_churn_rate, 2) AS avg_churn_rate,
    CASE
        WHEN monthly_churn_rate_pct > avg_churn_rate + churn_stddev
            THEN 'High Churn Month'
        ELSE 'Normal Churn Month'
    END AS churn_status
FROM churn_analysis
ORDER BY monthly_churn_rate_pct DESC;

-- ============================================================================
-- END OF PROJECT SCRIPT
-- ============================================================================


-- ============================================================================
-- 21. SOURCE RECONCILIATION / EXECUTIVE KPI VALIDATION
-- Business question: Do the customer-level and monthly summary sources agree?
-- CSV audit finding: 287 active rows in subscriptions vs 281 active customers
-- in monthly_revenue for 2025-12. Investigate; do not hard-code a correction.
-- ============================================================================
SELECT
    COUNT(*) AS subscription_rows,
    COUNT(DISTINCT customer_id) AS unique_customer_ids,
    SUM(CASE WHEN churned = 'Yes' THEN 1 ELSE 0 END) AS churned_customers,
    SUM(CASE WHEN churned = 'No' THEN 1 ELSE 0 END) AS active_customers
FROM subscriptions;

SELECT
    SUM(new_customers) AS total_new_customers,
    SUM(churned_customers) AS total_churned_customers,
    SUM(new_customers) - SUM(churned_customers) AS implied_net_customers,
    MAX(CASE WHEN `month` = '2025-12' THEN total_active_customers END)
        AS dec_2025_reported_active_customers
FROM monthly_revenue;

SELECT
    (SELECT COUNT(*) FROM subscriptions WHERE churned = 'No')
        AS subscription_active_customers,
    (SELECT total_active_customers
     FROM monthly_revenue
     WHERE `month` = '2025-12')
        AS monthly_summary_active_customers,
    (SELECT COUNT(*) FROM subscriptions WHERE churned = 'No')
      - (SELECT total_active_customers
         FROM monthly_revenue
         WHERE `month` = '2025-12') AS active_customer_difference;

-- Check duplicate months (expected: no rows).
SELECT `month`, COUNT(*) AS records_per_month
FROM monthly_revenue
GROUP BY `month`
HAVING COUNT(*) <> 1
ORDER BY `month`;

-- Check for negative monthly summary metrics.
SELECT *
FROM monthly_revenue
WHERE total_active_customers < 0
   OR total_mrr < 0
   OR new_customers < 0
   OR churned_customers < 0;

-- ============================================================================
-- ANALYTICAL REMINDERS
-- 1. Overall subscription-table churn is cumulative status mix, not monthly.
-- 2. Churned-customer revenue sum is estimated exposure, not cancellation MRR.
-- 3. CLV is revenue-based; company CAC is not plan/channel-specific.
-- 4. Do not label MRR movement as GRR or NRR.
-- 5. Risk score is heuristic, not a validated prediction.
-- 6. Segment associations do not prove causation.
-- ============================================================================
