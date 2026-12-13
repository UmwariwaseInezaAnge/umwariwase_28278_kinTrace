# Phase IV — Tables, Data Loading and Validation (KinTrace)

Student: Umwariwase Ineza Ange · ID 28278 · Group: i · PDB: `i_28278_umwariwase_kintrace_db` · Run as `umwariwase_admin`

## Run order (SQL*Plus, from the repository root)

```
sqlplus /nolog
SQL> @database/ddl/01_create_tables.sql
SQL> @database/ddl/02_constraints.sql
SQL> @database/ddl/03_indexes.sql
SQL> @database/dml/05_staging_load.sql        -- creates the staging table
-- then, in a normal command prompt (NOT in SQL*Plus), from the repository root:
sqlldr userid=umwariwase_admin/<your_password>@//localhost:1521/i_28278_kintrace_db control=database/dml/05_staging_load.ctl log=screenshots/04_05_sqlldr.log
SQL> @database/dml/06_clean.sql
SQL> @database/dml/07_load_tables.sql
SQL> @database/ddl/04_views.sql                -- after the load so the views show data
SQL> @database/tests/08_constraint_tests.sql
SQL> @database/tests/09_cascade_tests.sql
SQL> @database/tests/10_validation.sql
SQL> @queries/phase4_test_queries.sql
SQL> @queries/index_plan_demo.sql
```

If `sqlldr` fails, run `database/dml/05b_staging_inserts_fallback.sql` instead (same data as INSERT statements), or use SQL Developer's Import Data wizard on `data/staging/deceased_persons_mexico_staging.csv` (UTF-8, header row).

## Results you should see (computed from the real file; compare with your output)

| Item | Expected |
|---|---|
| `STG_DECEASED_RAW` rows | 1,405 |
| Rows after cleaning (`STG_DECEASED_CLEAN`, `DECEASED_PERSON`, `FORENSIC_CASE`) | 1,189 (1,405 − 216 exact duplicates) |
| `STATE` / `LOCATION` / `FACILITY` | 33 / 64 / 8 |
| `IDENTIFYING_MARK` | 371 (188 signs + 51 scars + 132 tattoos) |
| `BELONGING` | 232 (228 clothing + 4 objects) |
| `RELATIVE` / `DECEASED_RELATIVE` | 3,775 / 3,804 (29 relatives are shared by two deceased persons) |
| `NOTIFICATION` | 0 (created by Phase V) |

Cleaning log (rows changed per step): carriage returns 0 · trim 1 · `S/D` to NULL 1,405 · `ANONIMIZADO` to NULL 1,405 · admission years converted 941 · birth years 1,115 · ages 93 · heights 42 · capture dates 1,405 · impossible admission years 3 · capture date typo 2 · height in cm 1 · skin variants 50 · eyes variants 177 · complexion variants 260 · place names 19 · text in the wrong column 4 + 1 + 1 · duplicates removed 216.

## Screenshots to take (each must show the PDB name)

`04_tables_constraints.png` (02) · `04_constraint_tests.png` (08, all 10 tests) · `04_cascade_tests.png` (09, sections A to E) · `04_indexes.png` (03) · `04_index_plan.png` (before and after) · `04_views.png` (04) · `04_cleaning_log.png` (06) · `04_load_counts.png` (07) · `04_validation.png` (10) · `04_queries.png`.
The text output of every script is also saved automatically in `screenshots/04_*_output.txt`.

## Honest notes

- Not run against Oracle by me (no Oracle here). Syntax of all queries was checked with a parser; run the scripts and send me any error.
- Relatives, facilities, deceased names and identification numbers are **demo data** (the dataset has none). Everything else is real.
- Removing exact duplicates is required by the assignment, but identical rows may be different people hidden by anonymisation. The raw table keeps all 1,405 rows.
