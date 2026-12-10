# NASA Contract Spending, FY2021–FY2025

An analysis of about **$101.5B in NASA prime contract obligations** across five federal fiscal years, covering who gets the money, how much of it is competed, and when it is spent. Built with DuckDB (data preparation in SQL) and Tableau Public (dashboard).

**[View the interactive dashboard on Tableau Public →](https://public.tableau.com/app/profile/stephen.watkins1958/viz/NASAContractSpendDashboard/NasaContractAwards1)**

![NASA-Contract-Spend/docs/NASA-Contract_Dashboard_Screencap.png](https://github.com/stephenwatkinsjr/NASA-Contract-Spend/blob/b06b9199d92528d44ad99760c4268dac6115b119/docs/NASA-Contract-Dashboard-Screencap.png)

> This is a personal project built entirely on public data from USAspending.gov. It is not affiliated with NASA and does not reflect the views of any employer.

---

## Business questions

1. How much does NASA spend on contracts, and how has that changed over time?
2. How concentrated is spend among a small number of vendors?
3. How much of that spend is competed, and how does that differ by vendor and by firm size?
4. Is spending evenly distributed across the fiscal year?

## Key findings

| # | Finding |
|---|---|
| 1 | NASA obligated about **$101.5B** in net contract dollars, rising from **$19.2B in FY2021 to $21.3B in FY2025** (+11.3%), across 34,340 awards and 6,248 vendors. |
| 2 | **Spend is concentrated.** The top 3 vendors account for 30% of dollars and the top 10 for 54%. Caltech (which operates the Jet Propulsion Laboratory) is the largest at about 12%, and SpaceX is second at about 10%. |
| 3 | **About 69% of dollars were competed** (78% excluding the Caltech/JPL contract, which is about 98% sole-source). By type: 52% full and open, 17% restricted (full and open after exclusion of sources, such as set-asides), under 1% other competed, and 31% not competed. |
| 4 | **Non-competed dollars are far more concentrated than competed ones.** Ten vendors hold about 85% of non-competed dollars, versus about 50% of competed dollars. The non-competed list leans toward long-standing prime contractors and research laboratories. |
| 5 | **Competition differs sharply by firm size.** Small businesses received about 18% of dollars, and about 96% of that was competed, mostly through restricted competition. For other-than-small firms, about 63% was competed (about 74% excluding Caltech/JPL). |
| 6 | **Spending is back-loaded.** The fourth fiscal quarter (July–September) accounts for 34% of dollars overall, ranging from 28% (FY2023) to 42% (FY2025) by year, and exceeds an even 25% every year. |
| 7 | **Five awarding offices write about 82% of dollars.** The Shared Services Center handles about 27% of transactions but only about 3.5% of dollars, which points to high-volume, low-value purchasing. |

### Suggested areas to examine (not conclusions)

- Review the largest remaining sole-source relationships after setting aside the structurally sole-source JPL contract, to see where re-competition or follow-on strategy might apply. The data cannot show whether competition was feasible for any given award.
- Look at smoothing the contracting calendar. A third or more of dollars landing in a single quarter puts pressure on contracting workloads.

## Data

- **Source:** [USAspending.gov](https://www.usaspending.gov/) Award Data Archive
- **Scope:** NASA prime **contract** transactions (not grants or other assistance), FY2021–FY2025 (October 1, 2020 – September 30, 2025)
- **Downloaded:** [DATE]
- **Size:** 125,878 transactions

The raw files are not stored in this repository. See "Reproducing the analysis" below to download them yourself.

## Method

Data preparation is done in SQL with [DuckDB](https://duckdb.org/), so the whole pipeline can be reproduced locally for free.

| Script | Purpose |
|---|---|
| `sql/01_load.sql` | Loads all CSVs into a raw table. Everything is read as text first, so messy values don't break type detection. |
| `sql/02_profile.sql` | Profiles the data: row counts per file, field checks, fiscal-year totals, top recipients, and data-quality counts. |
| `sql/03_clean.sql` | Builds a typed, cleaned transaction table with fiscal calendar fields, standardized vendor names, competition groupings, and validation checks. |
| `sql/04_extract.sql` | Builds the Tableau extracts and exports them to CSV, with reconciliation checks. |

### Key data decisions

- **Net obligations** are the sum of each transaction's obligated amount, including negative amounts (de-obligations). Obligations are commitments, not payments.
- **Awards** are counted as distinct contract award keys with at least one transaction in the period. They include older contracts modified during it.
- **Cumulative award totals are never summed.** The `total_dollars_obligated` field repeats on every modification of an award, so summing it would count the same money many times. All dollar figures use the per-transaction obligation.
- **Fiscal calendar:** October is fiscal month 1, and Q4 is July–September.
- **Competition groups** are built from the `extent_competed` field:
  - *Full and open:* full and open competition
  - *Restricted:* full and open competition after exclusion of sources
  - *Other competed:* competed under simplified acquisition procedures, and competitive delivery orders
  - *Not competed:* not competed, not competed under SAP, not available for competition, non-competitive delivery orders, and follow-on to competed action (a judgment call that affects one row)
  - *Unknown:* no value (about $18M, or under 0.1% of dollars, excluded from competition charts)
- **Caltech (JPL) flag:** awards to the California Institute of Technology, which operates NASA's Jet Propulsion Laboratory, are flagged so the dashboard can show results with and without them. It is the largest single vendor, at about 12% of dollars and consistently 11–13% each year.
- **Vendors are grouped by recipient name**, so subsidiaries of the same parent company appear separately.
- **Validation:** each stage reconciles row counts (125,878) and net obligations ($101,452,139,995), and there are no duplicate rows.

## Dashboard

The Tableau Public workbook has three pages:

1. **Overview:** KPIs, key takeaways, fiscal-year trend, and quarterly timing
2. **Competition and vendors:** competition by business size, vendor concentration, and awarding office (which filters the other charts)
3. **Categories, geography, and about the data:** spend by NAICS category, awards by state, and definitions

A toggle on every page lets viewers include or exclude the Caltech (JPL) contract.

## Reproducing the analysis

1. **Download the data** from the USAspending.gov Award Data Archive: agency = National Aeronautics and Space Administration, award type = Contracts, fiscal years 2021 through 2025 (full files). Unzip the CSVs into a `raw/` folder.
2. **Install DuckDB** (see [duckdb.org](https://duckdb.org/)) and create `sql/` and `extracts/` folders next to `raw/`.
3. **Run the scripts in order** from the project folder:

   ```
   duckdb nasa.duckdb
   .read sql/01_load.sql
   .read sql/02_profile.sql
   .read sql/03_clean.sql
   .read sql/04_extract.sql
   ```

4. **Open the exported CSVs** in `extracts/` in Tableau (or any BI tool).

Column names in USAspending files can change over time. If a script errors, run `DESCRIBE raw_contracts;` and compare the field names.

## Limitations

- Figures describe **obligations by award date**, not outlays or performance.
- **Awarding office** is where a contract was written, not necessarily where the work is done.
- "Competed" includes restricted competition, such as set-asides, which is not the same as open competition.
- Patterns shown are **descriptive**. For example, the Q4 concentration is consistent with year-end obligation behavior, but the data cannot establish its cause.
- Contract data is updated and corrected over time, so a download made later may differ slightly.

## Tools

DuckDB (SQL) · Tableau Public · USAspending.gov data

## Author

[YOUR NAME] · [LinkedIn](https://www.linkedin.com/in/swatkinsjr/)

## License

Code is released under the [MIT License](LICENSE) (add a `LICENSE` file when you create the repository). The underlying data is public-domain U.S. government data from USAspending.gov.
