# Phase V — PL/SQL Development (KinTrace)

Student: Umwariwase Ineza Ange · ID 28278 · Group: i · Project: KinTrace · PDB: `i_28278_umwariwase_kintrace_db`

These answers were written **before** the code and the code follows them. All code works on the Phase IV tables.

## What was built

| Component | Objects | Question it answers |
|---|---|---|
| Procedures (4 standalone + 2 in the package) | `sp_register_deceased`, `sp_add_relative`, `sp_verify_visitor`, `sp_mark_claimed`; package procedures `generate_notifications`, `cancel_pending` | The tasks that change data are: registering a deceased person, adding a relative, marking a body claimed, generating notifications and cancelling them. Searching only reads. |
| Functions (5) | `fn_is_valid_id` (validate), `fn_find_person` (look up), `fn_is_relative_verified` (validate), `fn_hours_unclaimed` (calculate), `fn_facility_text` (look up) | Calculate how long a body is unclaimed, validate an ID number and a visitor, look up a person and the hospital or mortuary. Each is called by procedures and can be called in SQL. |
| Package (2) | `pkg_kintrace_config` (constants, error codes, record type) and `pkg_kintrace_notify` (everything about notification) | Public: `generate_notifications`, `cancel_pending`. **Private** (body only): `build_message`. |
| Explicit cursor | `c_due` in `generate_notifications` (with a parameter) | The process that handles many rows is the 24-hour notification run: one row for every relative of every overdue case (about 3,800 rows on the loaded data). |
| Window functions (5) | `plsql/analytics/01` to `05`: RANK/DENSE_RANK, running SUM, LAG/LEAD, ROW_NUMBER with PARTITION, NTILE | Ranking, comparison with the previous or next row, running total. |
| Exception handling | every subprogram | See question 4 below. |
| Transactions | `sp_register_deceased`, `sp_mark_claimed`, `generate_notifications` | Registration (person + case + relatives), claiming (status + cancel messages) and a notification run each succeed or fail as one unit. |

### Parameters of each procedure

| Procedure | IN | OUT | IN OUT |
|---|---|---|---|
| `sp_register_deceased` | name, id number, gender, location, facility, table of relatives | person_id, case_id | none |
| `sp_add_relative` | person_id, name, id number, phone, relationship, e-mail (optional) | relative_id | none |
| `sp_verify_visitor` | search text, visitor id number | result (GRANTED / DENIED / NOT_FOUND / AMBIGUOUS), name, hospital or mortuary text | none |
| `sp_mark_claimed` | case_id | number of cancelled notifications | claimed_at (pass NULL to use the current time; the saved time comes back) |
| `generate_notifications` | case_id (optional), dispatch Y/N | created, sent | none |

### Why bulk processing is faster here

The notification run must insert one row per relative of every overdue case. A loop that inserts one row at a time switches between the PL/SQL engine and the SQL engine for every row. `BULK COLLECT ... LIMIT 500` fetches 500 rows in one trip and `FORALL` sends all 500 inserts in one trip, so thousands of rows cost only a few switches. For a single case (3 or 4 rows) the difference is invisible; for the whole table (about 3,800 rows) it matters.

## Design questions

**1. Which business problem does each procedure and function solve, and why in the database?**
`sp_register_deceased` records a body, its case and at least three relatives in one step, so a person can never exist without relatives. `sp_add_relative` adds a relative, re-using a relative who is already known. `sp_verify_visitor` is the visitor search: find the person, check the visitor's ID number against the registered relatives, reveal the name and the facility only when they match. `sp_mark_claimed` closes a case and stops the messages. `generate_notifications` sends the automatic message after 24 hours. `fn_is_valid_id` stops bad ID numbers, `fn_find_person` finds a person, `fn_is_relative_verified` does the identity check, `fn_hours_unclaimed` measures the 24-hour rule, `fn_facility_text` finds where the body is.
They live in the database because the rules (three relatives, 24 hours, who may see what) must be the same for every application that uses the data (web page, phone app, a batch job); the data never travels to the application to be checked; and a transaction is guaranteed to be complete on the server.

**2. How will the code keep working if a column's type or size changes?**
Every parameter and variable that holds a column value is declared with `%TYPE` (for example `deceased_person.full_name%TYPE`) and cursor rows use the same columns, so changing `VARCHAR2(120)` to `VARCHAR2(200)` needs no code change. The record type for relatives uses `%TYPE` too. Only the 16-digit rule is a number in the code, and it is a constant (question 3).

**3. Which values might change, and how are they kept out of the code?**
The minimum number of relatives (3), the notification delay (24 hours), the ID length (16), the batch size (500), the status words and the error numbers. They are constants in `pkg_kintrace_config`. To change the delay to 48 hours, one line is edited and the package recompiled; every procedure and the cursor use the new value. (The Phase IV view `vw_unclaimed_over_24h` keeps its own 24 in its name and definition because it is only a report.)

**4. Which Oracle errors can each subprogram raise, and how are they turned into clear messages?**

| Subprogram | Oracle error that can happen | What the user sees |
|---|---|---|
| `fn_find_person` | NO_DATA_FOUND, TOO_MANY_ROWS | ORA-20003 "No deceased person was found for: ..." / ORA-20004 "Several persons have this name. Please search with the identification number." |
| `fn_hours_unclaimed`, `fn_facility_text` | NO_DATA_FOUND | ORA-20003 "Case ... does not exist." |
| `fn_is_valid_id`, `fn_is_relative_verified` | any unexpected error | ORA-20008 with the original message |
| `sp_register_deceased` | DUP_VAL_ON_INDEX (ORA-00001), CHECK violation (ORA-02290), foreign key (ORA-02291) | ORA-20002 "already registered. Nothing was saved." / ORA-20007 "A value is not allowed ... Nothing was saved." ; our own errors (ORA-20001 bad ID, ORA-20005 too few relatives) pass through unchanged |
| `sp_add_relative` | ORA-00001, ORA-02290, ORA-02291 | ORA-20002 "already linked" / ORA-20007 "check the phone, e-mail and relationship" / ORA-20003 "person does not exist" |
| `sp_verify_visitor` | not found, ambiguous | no error: the OUT result says NOT_FOUND or AMBIGUOUS |
| `sp_mark_claimed` | NO_DATA_FOUND, already claimed, time before registration | ORA-20003 / ORA-20006 / ORA-20007 |
| `generate_notifications`, `cancel_pending` | any error | ORA-20008 "Notification run failed and was undone" |

Predefined exceptions used: NO_DATA_FOUND, TOO_MANY_ROWS, DUP_VAL_ON_INDEX. User-defined: error numbers -20001 to -20008 (`RAISE_APPLICATION_ERROR`) and named exceptions bound with `PRAGMA EXCEPTION_INIT` for ORA-02290, ORA-02291, ORA-20003 and ORA-20004.

**5. Where should each COMMIT be?**
Rule: *a procedure that completes one whole business task commits; a helper that is only one step of a bigger task does not.* `sp_register_deceased`, `sp_mark_claimed` and `generate_notifications` each commit once, at the very end, because the administrator or a job calls them as one action and nothing else needs to be in the same transaction. `sp_add_relative` and `cancel_pending` never commit, because they are steps inside larger actions: the caller decides, and a failure later in the action can still undo them. `sp_verify_visitor` only reads.

**6. What does each window-function result tell the business, and what decision follows?**

| File | Result | Decision |
|---|---|---|
| `01_rank_facilities.sql` | Rank of each facility by unclaimed bodies (RANK shows ties with gaps, DENSE_RANK without) | Which hospital or mortuary needs more storage space or a visit first |
| `02_running_total_registrations.sql` | Registrations per day and running total | How the workload builds up; plan staff and storage |
| `03_daily_change_lag_lead.sql` | Today compared with the previous and next day | A jump up means more families will ask for information soon |
| `04_top_places_per_state.sql` | Top 3 places per state by cases | Where search and identification teams should concentrate |
| `05_age_groups_ntile.sql` | Four equal age groups and their age limits | Which age ranges are common, so the right identification checks are prepared |

**7. How do I prove every object compiled without errors?**
Each script ends with `SHOW ERRORS` and a query of `USER_OBJECTS` for that object (STATUS = VALID). `plsql/00_compile_check.sql` lists every package, package body, function and procedure and queries `USER_ERRORS` (expected: no rows); the same proof is in the test report. The output is saved in `screenshots/05_*_output.txt`.

**8. Naming convention**

| Item | Prefix / style | Example |
|---|---|---|
| Procedure | `sp_` + verb | `sp_mark_claimed` |
| Function | `fn_` + what it returns | `fn_hours_unclaimed` |
| Package | `pkg_kintrace_` + topic | `pkg_kintrace_notify` |
| Cursor | `c_` | `c_due` |
| Cursor parameter | `cp_` | `cp_case_id` |
| Exception | `e_` | `e_not_found` |
| Parameter | `p_` | `p_case_id` |
| Local variable | `v_` | `v_person` |
| Collection / record type | `t_` | `t_relative_tab` |
| Collection variable | `l_` | `l_case` |
| Constant | `c_` (inside the config package) | `c_min_relatives` |
Names are lower-case with underscores, in English, and say what the object does. A convention matters because the prefix tells the reader what kind of thing a name is without looking for its declaration, it prevents a variable from having the same name as a column (the classic `case_id = case_id` bug), and a team (or a lecturer) can read someone else's code quickly.

## Testing questions

The 75 tests are listed with their expected result in `tests/test_plan.md` and recorded with expected versus actual in the table `TEST_LOG`.
1. **Normal inputs** succeed: category NORMAL (for example a registered relative is GRANTED).
2. **Edge cases** sit on the rule boundaries: exactly 3 relatives, 4 relatives, 15/16/17 digits, 23 h 59 min versus 24 h 01 min, claim time equal to registration time, a name with spaces and capital letters, a second notification run.
3. **Invalid inputs** raise the error listed in question 4: category INVALID.
4. **Recording:** `sp_test_record` writes scenario, expected, actual and PASS/FAIL into `TEST_LOG`, saved even when the test rolls back (autonomous transaction). `tests/05_test_report_and_cleanup.sql` prints the full list.
5. **A transaction that fails part-way leaves the data unchanged:** the test gives `sp_register_deceased` three relatives where the third has a wrong phone. The person and two relatives are already inserted when the error happens; afterwards the tests count 0 rows for all of them.

## How to run (SQL*Plus, from the repository root)

```
SQL> @plsql/run_all.sql                       -- compiles everything in the right order
SQL> @tests/01_test_setup.sql
SQL> @tests/02_test_functions.sql
SQL> @tests/03_test_procedures.sql
SQL> @tests/04_test_package_and_claim.sql
SQL> @tests/05_test_report_and_cleanup.sql
SQL> @plsql/analytics/01_rank_facilities.sql  (and 02 to 05)
```
Run these **before** the Phase VI triggers exist: the weekday rule would block the test inserts on a weekday.
