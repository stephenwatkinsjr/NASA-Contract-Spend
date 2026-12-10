-- 03_clean.sql: typed, cleaned transaction table for NASA contracts

CREATE OR REPLACE TABLE clean_transactions AS
WITH typed AS (
    SELECT
        contract_award_unique_key,
        award_id_piid,
        TRY_CAST(action_date AS DATE) AS action_date,
        TRY_CAST(federal_action_obligation AS DECIMAL(18,2)) AS obligation,

        COALESCE(NULLIF(UPPER(TRIM(recipient_name)), ''), 'UNKNOWN VENDOR') AS vendor,
        NULLIF(TRIM(recipient_uei), '') AS vendor_uei,


        NULLIF(TRIM(awarding_sub_agency_name), '') AS sub_agency,
	NULLIF(TRIM(awarding_office_name), '') AS awarding_office, --new
        NULLIF(TRIM(funding_office_name), '') AS funding_office, --new
        NULLIF(TRIM(contracting_officers_determination_of_business_size), '') AS business_size, --new
        NULLIF(TRIM(naics_code), '') AS naics_code,
        NULLIF(TRIM(naics_description), '') AS naics_description,
        NULLIF(TRIM(product_or_service_code), '') AS psc_code,
        NULLIF(TRIM(product_or_service_code_description), '') AS psc_description,
        NULLIF(TRIM(primary_place_of_performance_state_code), '') AS state_code,

        NULLIF(TRIM(extent_competed), '') AS extent_competed_raw,
        NULLIF(TRIM(type_of_contract_pricing), '') AS pricing_type,
        TRY_CAST(number_of_offers_received AS INTEGER) AS offers_received,

        TRY_CAST(action_date_fiscal_year AS INTEGER) AS fy_reported
    FROM raw_contracts
),
derived AS (
    SELECT
        *,
        -- Fiscal year: use the reported value, fall back to calculating it
        COALESCE(fy_reported,
                 YEAR(action_date) + CASE WHEN MONTH(action_date) >= 10 THEN 1 ELSE 0 END
        ) AS fiscal_year,
        -- Fiscal month: October = 1 ... September = 12
        ((MONTH(action_date) + 2) % 12) + 1 AS fiscal_month
    FROM typed
)
SELECT
    contract_award_unique_key,
    award_id_piid,
    action_date,
    fiscal_year,
    fiscal_month,
    'Q' || CAST(CEIL(fiscal_month / 3.0) AS INTEGER) AS fiscal_quarter,
    obligation,
    (obligation < 0) AS is_deobligation,
    vendor,
    vendor_uei,
    -- Flag for the JPL toggle: adjust the pattern after checking top recipients
    (vendor LIKE '%CALIFORNIA INSTITUTE OF TECHNOLOGY%') AS is_jpl,
    awarding_office,
    REPLACE(awarding_office, 'NASA ', '') AS awarding_office_short,
    funding_office,
    CASE WHEN funding_office IS NULL THEN 'Unknown'
         WHEN funding_office LIKE 'NASA%' THEN 'NASA'
         ELSE 'Other agency' END AS funding_source,
    business_size,
    naics_code,
    naics_description,
    psc_code,
    psc_description,
    state_code,
    extent_competed_raw,
    CASE
        WHEN extent_competed_raw IN (
                'NOT COMPETED',
                'NOT COMPETED UNDER SAP',
                'NOT AVAILABLE FOR COMPETITION',
                'NON-COMPETITIVE DELIVERY ORDER',
                'FOLLOW ON TO COMPETED ACTION')           THEN 'Not competed'
        WHEN extent_competed_raw IN (
                'FULL AND OPEN COMPETITION',
                'FULL AND OPEN COMPETITION AFTER EXCLUSION OF SOURCES',
                'COMPETED UNDER SAP',
                'COMPETITIVE DELIVERY ORDER')             THEN 'Competed'
        ELSE 'Unknown / other'
    END AS competition_group,
    CASE
        WHEN extent_competed_raw = 'FULL AND OPEN COMPETITION' THEN 'Full and open'
        WHEN extent_competed_raw = 'FULL AND OPEN COMPETITION AFTER EXCLUSION OF SOURCES' THEN 'Restricted competition'
        WHEN extent_competed_raw IN ('COMPETED UNDER SAP', 'COMPETITIVE DELIVERY ORDER') THEN 'Other competed'
        WHEN extent_competed_raw IN ('NOT COMPETED', 'NOT COMPETED UNDER SAP',
             'NOT AVAILABLE FOR COMPETITION', 'NON-COMPETITIVE DELIVERY ORDER',
             'FOLLOW ON TO COMPETED ACTION') THEN 'Not competed'
        ELSE 'Unknown'
    END AS competition_detail,
    pricing_type,
    offers_received
FROM derived
WHERE action_date IS NOT NULL
  AND obligation IS NOT NULL
  AND fiscal_year BETWEEN 2021 AND 2025;

-- ---------- Validation checks ----------

-- 1. Rows kept vs. rows loaded
SELECT (SELECT COUNT(*) FROM raw_contracts)     AS raw_rows,
       (SELECT COUNT(*) FROM clean_transactions) AS clean_rows;

-- 2. Net obligations: raw vs. clean (should match unless rows were dropped)
SELECT
  (SELECT ROUND(SUM(TRY_CAST(federal_action_obligation AS DECIMAL(18,2)))) FROM raw_contracts)  AS raw_total,
  (SELECT ROUND(SUM(obligation)) FROM clean_transactions)                                       AS clean_total;

-- 3. Fiscal years present
SELECT fiscal_year, COUNT(*) AS transactions, ROUND(SUM(obligation)) AS net_obligations
FROM clean_transactions GROUP BY fiscal_year ORDER BY fiscal_year;

-- 4. Competition grouping results
SELECT competition_group, extent_competed_raw, COUNT(*) AS transactions
FROM clean_transactions
GROUP BY ALL ORDER BY competition_group, transactions DESC;

-- 5. JPL flag: confirm it captures the intended vendor
SELECT vendor, ROUND(SUM(obligation)) AS net_obligations
FROM clean_transactions WHERE is_jpl GROUP BY vendor;

-- 6. Exact duplicate rows in the raw data
SELECT (SELECT COUNT(*) FROM raw_contracts)
     - (SELECT COUNT(*) FROM (SELECT DISTINCT * EXCLUDE (filename) FROM raw_contracts)) AS duplicate_rows;