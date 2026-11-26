# CSE 460 Group Project

Fall 2026 semester project for CSE 460: Data Models and Query Language.

## Team
- Tin Nguyen
- Vansh Shah
- Benjamin MacLauchlin

## Project Overview
...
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
 
Needs PostgreSQL 15 or later and Python 3.
 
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