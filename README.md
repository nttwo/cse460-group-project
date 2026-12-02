# CSE 460 Group Project

Fall 2026 semester project for CSE 460: Data Models and Query Language.

## Team
- Tin Nguyen
- Vansh Shah
- Benjamin MacLauchlin

## Project Overview
A PostgreSQL database built from NYC's restaurant inspection data. The city's
single large table is split into 8 BCNF tables (restaurant, building,
neighborhood_administration, cuisine, enforcement_action, inspection,
violation, citation) and loaded with the full dataset (440,882 rows).

Repository: https://github.com/nttwo/cse460-group-project

## Repository layout
- `db/` - `clean.py`, `create.sql` (tables + trigger), `load.sql` (bulk load)
- `data/` - the 8 cleaned CSV files that `load.sql` loads
- `queries/` - `queries.sql`, `function.sql`, `procedure.sql` (Task 5),
  `transaction_trigger.sql` (Task 6), `t7_indexing.sql` (Task 7)
- `queries/output/` - psql output of Task 6 and Task 7
- `screenshots/` - query results used in the report

## Data Source
- NYC Department of Health and Mental Hygiene. NYC Restaurant Inspection Results, NYC Open Data
- Snapshot downloaded: October 17, 2026
- [Official NYC Open Data dataset](https://data.cityofnewyork.us/Health/DOHMH-New-York-City-Restaurant-Inspection-Results/43nn-pn8j)

## Downloading the Raw Dataset
To download it:

1. Open this GitHub repository.
2. Navigate to **Tag**.
3. Open the release titled "dataset-2026-10-17".
4. Under **Assets**, download `DOHMH_New_York_City_Restaurant_Inspection_Results_20261017.csv`.

## How to build
 
1. Normalize the CSV files. From inside `db/`:
   ```
   python clean.py raw\DOHMH_New_York_City_Restaurant_Inspection_Results_20261017.csv ..\data
   ```
2. In psql, create the database:
   ```
   CREATE DATABASE restaurant_db;
   \c restaurant_db
   ```
3. Go to the `db` folder and load:
   ```
   \cd 'C:/path/to/cse460-group-project/db'
   \i load.sql
   ```
   The last query prints the number of rows in each table.

## How to run the queries
After `\i load.sql`, stay in the `db` folder in psql and run these in order:
```
\i ../queries/queries.sql
\i ../queries/function.sql
\i ../queries/procedure.sql
\set ON_ERROR_STOP off
\i ../queries/transaction_trigger.sql
\i ../queries/t7_indexing.sql
```
- `queries.sql`: Q1-Q11 (insert, update, select, delete).
- `function.sql` / `procedure.sql`: create `critical_count` and `add_inspection`, then test them.
- `transaction_trigger.sql`: T1 commits; T2 fails on purpose (score -5), the trigger
  raises an error, and after `ROLLBACK` the check shows `0 | 0`.
  `ON_ERROR_STOP` must be off, because `load.sql` turns it on and the T2 error would stop psql.
- `t7_indexing.sql`: `EXPLAIN ANALYZE` of 3 queries before and after creating the indexes.

The queries change the data, so run `\i load.sql` again before running them a second time.
