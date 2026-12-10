-- 04_extract.sql: build Tableau-ready extracts and export to CSV

-- 1. Transaction-level extract (lean column set)
CREATE OR REPLACE TABLE extract_transactions AS
SELECT
    contract_award_unique_key,
    award_id_piid,
    action_date,
    DATE_TRUNC('month', action_date) AS month_start,
    fiscal_year,
    fiscal_quarter,
    fiscal_month,
    vendor,
    is_jpl,
    awarding_office, --new; removed sub_agency
    awarding_office_short, --new
    funding_office, --new
    funding_source, --new
    business_size, --new
    naics_code,
    naics_code || ' - ' || naics_description AS naics_label,
    psc_description,
    state_code,
    competition_group,
    competition_detail,
    extent_competed_raw,
    pricing_type,
    offers_received,
    obligation,
    is_deobligation
FROM clean_transactions;

-- 2. Vendor summary for the concentration (Pareto) view
CREATE OR REPLACE TABLE extract_vendor_summary AS
WITH v AS (
    SELECT vendor,
           BOOL_OR(is_jpl) AS is_jpl,
           COUNT(DISTINCT contract_award_unique_key) AS awards,
           COUNT(*) AS transactions,
           SUM(obligation) AS net_obligations
    FROM clean_transactions
    GROUP BY vendor
)
SELECT
    vendor,
    is_jpl,
    awards,
    transactions,
    net_obligations,
    RANK() OVER (ORDER BY net_obligations DESC) AS vendor_rank,
    ROUND(100.0 * net_obligations / SUM(net_obligations) OVER (), 2) AS share_pct,
    ROUND(100.0 * SUM(net_obligations) OVER (
              ORDER BY net_obligations DESC
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
          / SUM(net_obligations) OVER (), 2) AS cumulative_pct
FROM v;

-- 3. Export to CSV
COPY extract_transactions    TO 'extracts/nasa_transactions.csv'    (HEADER, DELIMITER ',');
COPY extract_vendor_summary  TO 'extracts/nasa_vendor_summary.csv'  (HEADER, DELIMITER ',');

-- ---------- Checks ----------

-- A. Extract reconciles to the cleaned data (expect 125878 rows, 101452139995)
SELECT COUNT(*) AS rows, ROUND(SUM(obligation)) AS net_obligations
FROM extract_transactions;

-- B. Competition by dollars, not just transaction counts
SELECT competition_group,
       COUNT(*) AS transactions,
       ROUND(SUM(obligation)) AS net_obligations,
       ROUND(100.0 * SUM(obligation) / SUM(SUM(obligation)) OVER (), 1) AS pct_of_dollars
FROM clean_transactions
GROUP BY competition_group
ORDER BY net_obligations DESC;

-- C. JPL share by fiscal year
SELECT fiscal_year,
       ROUND(SUM(obligation)) AS total,
       ROUND(SUM(obligation) FILTER (WHERE is_jpl)) AS jpl,
       ROUND(100.0 * SUM(obligation) FILTER (WHERE is_jpl) / SUM(obligation), 1) AS jpl_pct
FROM clean_transactions
GROUP BY fiscal_year
ORDER BY fiscal_year;

-- D. Top 10 vendors with share and cumulative share
SELECT vendor_rank, vendor, ROUND(net_obligations) AS net_obligations, share_pct, cumulative_pct
FROM extract_vendor_summary
ORDER BY vendor_rank
LIMIT 10;