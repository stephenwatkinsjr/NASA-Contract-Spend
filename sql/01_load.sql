-- 01_load.sql: load all NASA contract CSVs into one raw table
CREATE OR REPLACE TABLE raw_contracts AS
SELECT *
FROM read_csv(
    'raw/*.csv',
    all_varchar = true,       -- read everything as text; we'll cast later
    union_by_name = true,     -- tolerate column differences between files
    filename = true           -- adds a column showing which file each row came from
);