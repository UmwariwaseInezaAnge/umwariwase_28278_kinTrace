# Phase VI Test Plan

Run `tests/06_test_rules.sql` as the owner. Each row below is recorded in `TEST_LOG` (expected versus actual). `-20101` = refused on a weekday, `-20102` = refused on a holiday, and `OK` = the change was accepted (then rolled back by the test).

| # | Category | Scenario | Pretend date | Expected |
|---|---|---|---|---|
| 1 | NORMAL | INSERT on a weekday (Friday) is denied | 2026-12-11 | -20101 |
| 2 | NORMAL | UPDATE on a weekday (Monday) is denied | 2026-12-14 | -20101 |
| 3 | NORMAL | DELETE on a weekday (Wednesday) is denied | 2026-12-16 | -20101 |
| 4 | NORMAL | INSERT on a weekend (Sunday) is allowed | 2026-12-13 | OK |
| 5 | NORMAL | INSERT on a holiday that is a Saturday (Boxing Day) is denied as HOLIDAY | 2026-12-26 | -20102 |
| 6 | EDGE | INSERT on a holiday that is a Friday (Christmas Day) is denied as HOLIDAY | 2026-12-25 | -20102 |
| 7 | EDGE | INSERT on a holiday that is a Monday (compensation day) is denied | 2026-12-28 | -20102 |
| 8 | EDGE | Year boundary: 1 January 2027 (holiday, Friday) is denied | 2027-01-01 | -20102 |
| 9 | EDGE | Year boundary: 3 January 2027 (Sunday, not a holiday) is allowed | 2027-01-03 | OK |
| 10 | NORMAL | Compound trigger: UPDATE of FORENSIC_CASE on a weekday is denied | 2026-12-14 | -20101 |
| 11 | NORMAL | Compound trigger: UPDATE of 3 rows of FORENSIC_CASE on a Sunday is allowed | 2026-12-13 | OK |
| 12 | EDGE | Simple trigger on RELATIVE: weekday denied even when 0 rows match | 2026-12-15 | -20101 |
| 13 | NORMAL | Simple trigger on DECEASED_RELATIVE: weekday denied | 2026-12-15 | -20101 |
| 14 | NORMAL | Simple trigger on IDENTIFYING_MARK: weekday denied | 2026-12-15 | -20101 |
| 15 | NORMAL | Simple trigger on BELONGING: weekday denied | 2026-12-15 | -20101 |
| 16 | NORMAL | fn_day_status: Monday | - | WEEKDAY |
| 17 | NORMAL | fn_day_status: Sunday that is not a holiday | - | ALLOWED |
| 18 | NORMAL | fn_day_status: Saturday that is a holiday (Boxing Day) | - | HOLIDAY |
| 19 | EDGE | fn_day_status: Friday that is a holiday returns HOLIDAY (more specific than WEEKDAY) | - | HOLIDAY |
| 20 | EDGE | fn_day_status: 31 December 2026 (Thursday) is a weekday | - | WEEKDAY |
| 21 | EDGE | fn_day_status: 3 January 2027 (Sunday) is allowed | - | ALLOWED |
| 22 | EDGE | fn_day_status: a time of day does not matter | - | HOLIDAY |
| 23 | NORMAL | Upcoming month from 12 December 2026 holds 5 holidays (25, 26, 28 Dec, 1, 2 Jan) | - | 5 |
| 24 | EDGE | End of year: upcoming month from 31 December 2026 reaches January 2027 (2 holidays) | - | 2 |
| 25 | EDGE | A month without holidays: from 2 February 2027 there are none | - | 0 |
| 26 | EDGE | End of month: from 31 January 2027 the window ends on 28 February | - | 0 |

## Security and SQL Injection Testing

Security and SQL injection tests were completed using the adapted SQL Developer scripts.

### Task 7 – Role and Permission Testing

- Visitor (`KT_WEB_USER`): unauthorized database operations were denied; visitor verification executed successfully.
- Employee (`KT_EMPLOYEE1`): permitted status checking worked; unauthorized operations were denied.
- Auditor (`KT_AUDITOR`): audit records could be read; unauthorized modifications and inserts were denied.
- Owner verification confirmed the audit records.

### Task 8 – SQL Injection Testing

- **Part 1 – Visitor search:** four injection attempts were rejected. The procedure returned `NOT_FOUND` or `DENIED` as expected.
- **Part 2 – Auditor search:** malicious username and result filters returned zero rows. Invalid sort input was rejected. Two long sort inputs returned `ORA-06502` because they exceeded the procedure's 30-character buffer; they were rejected before reaching dynamic SQL.
- **Part 3 – Unsafe versus safe SQL:** the unsafe demonstration returned 20 audit rows, while the safe comparison returned 0 rows for the same attack text.
- The temporary demonstration procedure was successfully dropped and verified absent afterward.

**Note:** The nine original holiday records from Task 1 were restored and verified. The `HOLIDAYS` table and its structure were preserved.