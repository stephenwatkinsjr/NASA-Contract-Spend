-- 02_profile.sql: first look at the data

-- Rows loaded per file (check each file loaded fully)
SELECT filename, COUNT(*) AS row_count
FROM raw_contracts
GROUP BY filename
ORDER BY filename;

-- Confirm the fields we plan to use exist (should return all 17)
SELECT column_name
FROM information_schema.columns
WHERE table_name = 'raw_contracts'
  AND column_name IN (
    'contract_award_unique_key', 'federal_action_obligation',
    'total_dollars_obligated', 'action_date', 'action_date_fiscal_year',
    'awarding_agency_name', 'awarding_sub_agency_name', 'recipient_name',
    'recipient_uei', 'naics_code', 'naics_description',
    'product_or_service_code', 'product_or_service_code_description',
    'primary_place_of_performance_state_code', 'extent_competed',
    'number_of_offers_received', 'type_of_contract_pricing')
ORDER BY column_name;

-- Transactions, distinct awards, and net dollars by fiscal year
SELECT action_date_fiscal_year,
       COUNT(*) AS transactions,
       COUNT(DISTINCT contract_award_unique_key) AS awards,
       ROUND(SUM(TRY_CAST(federal_action_obligation AS DECIMAL(18,2)))) AS net_obligations
FROM raw_contracts
GROUP BY action_date_fiscal_year
ORDER BY action_date_fiscal_year;

-- Confirm the agency is only NASA
SELECT awarding_agency_name, COUNT(*) AS transactions
FROM raw_contracts
GROUP BY awarding_agency_name;

-- Top 10 recipients by obligations (looking for the JPL effect)
SELECT recipient_name,
       ROUND(SUM(TRY_CAST(federal_action_obligation AS DECIMAL(18,2)))) AS net_obligations
FROM raw_contracts
GROUP BY recipient_name
ORDER BY net_obligations DESC
LIMIT 10;

-- Data quality checks
SELECT
  COUNT(*) FILTER (WHERE TRY_CAST(federal_action_obligation AS DECIMAL(18,2)) < 0) AS negative_obligation_rows,
  COUNT(*) FILTER (WHERE recipient_name IS NULL OR recipient_name = '') AS missing_vendor_rows,
  COUNT(*) FILTER (WHERE extent_competed IS NULL OR extent_competed = '') AS missing_competition_rows
FROM raw_contracts;