# TEST PLAN AND EXPECTED RESULTS – PHASE V

**Project:** KinTrace – Deceased Body Identification and Relative Tracing System  
**Course:** INSY 8311 – Database Development with PL/SQL  
**Phase:** V – PL/SQL Testing and Validation

## 1. Introduction

This test plan describes the 75 test cases used to verify the functionality and reliability of the KinTrace PL/SQL implementation.

Each test is recorded by the procedure `SP_TEST_RECORD` in the `TEST_LOG` table. The table stores the expected result, actual result, and test outcome (PASS or FAIL).

The tests cover:
- Normal inputs that should be accepted.
- Edge cases that test business-rule boundaries.
- Invalid inputs that should be rejected with the appropriate error codes.
- Transaction handling and rollback when an operation fails.
- Notification generation and dispatch.
- Claim processing and cancellation of pending notifications.

## 2. Test Execution Order

The final successful execution was performed in SQL Developer in the following order:

1. `01_test_setup.sql` – creates and prepares the test log and test data.
2. `03_test_procedures.sql` – tests the three stored procedures.
3. `02_test_functions.sql` – tests the five functions.
4. `04_test_package_and_claim.sql` – tests notification generation and claim processing.
5. `05A_final_test_report.sql` – displays the final test results and compilation audit.

The procedure tests were executed before the function tests. Therefore, the test numbers below follow the actual successful execution order recorded in `TEST_LOG`, rather than the original order in which the test plan was drafted.

## 3. Test Cases and Expected Results

The **Expected** column describes the result that the implementation must produce. The actual result is compared with the expected result and recorded as PASS or FAIL in `TEST_LOG`.

### A. Stored Procedure Tests

#### A1. SP_REGISTER_DECEASED (Tests 1–13)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 1 | NORMAL | Register a deceased person with 3 relatives (minimum): person_id returned | 1 |
| 2 | NORMAL | Three relatives successfully linked to the deceased person | 3 |
| 3 | NORMAL | Newly registered forensic case starts with UNCLAIMED status | UNCLAIMED |
| 4 | EDGE | Register a deceased person with 4 relatives (more than the minimum) | 4 |
| 5 | INVALID | Attempt registration with only 2 relatives | error -20005 |
| 6 | INVALID | After refusal, no person is saved (person count unchanged) | unchanged |
| 7 | INVALID | Identification number is not 16 digits | error -20001 |
| 8 | INVALID | Identification number is already registered | error -20002 |
| 9 | INVALID | Duplicate registration is refused and its newly inserted relative is rolled back | 0 |
| 10 | INVALID | Gender is not an allowed value | error -20007 |
| 11 | INVALID | Third relative has an invalid phone number (failure part-way) | error -20007 |
| 12 | INVALID | Part-way failure: deceased person is not saved after rollback to savepoint | 0 |
| 13 | INVALID | Part-way failure: first two relatives are not saved | 0 |

#### A2. SP_ADD_RELATIVE (Tests 14–20)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 14 | NORMAL | Add a new relative to T1 (T1 now has 4 relatives) | 4 |
| 15 | EDGE | Link the same relative to a second deceased person and reuse the existing relative_id | 1 |
| 16 | EDGE | Reused relative still exists as only one row in RELATIVE | 1 |
| 17 | INVALID | Attempt to link a relative already linked to the same person | error -20002 |
| 18 | INVALID | Relative identification number is not 16 digits | error -20001 |
| 19 | INVALID | Relative phone number is not in international format | error -20007 |
| 20 | INVALID | Deceased person does not exist | error -20003 |

#### A3. SP_VERIFY_VISITOR (Tests 21–31)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 21 | NORMAL | Registered relative is verified successfully | GRANTED |
| 22 | NORMAL | GRANTED result displays the deceased person's name | Zzyx Testfirst |
| 23 | NORMAL | GRANTED result displays the hospital or mortuary information | 1 |
| 24 | NORMAL | Search by identification number with another registered relative | GRANTED |
| 25 | EDGE | Inputs containing spaces and lowercase letters are accepted | GRANTED |
| 26 | INVALID | Visitor is not a relative of the searched person | DENIED |
| 27 | INVALID | DENIED result does not reveal deceased-person information | (null) |
| 28 | INVALID | Visitor identification number is badly formatted | DENIED |
| 29 | INVALID | Unknown deceased person's name | NOT_FOUND |
| 30 | INVALID | Name is shared by several persons | AMBIGUOUS |
| 31 | INVALID | Empty search text | error -20007 |

### B. Function Tests

#### B1. FN_IS_VALID_ID (Tests 32–37)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 32 | NORMAL | Identification number contains exactly 16 digits | Y |
| 33 | EDGE | Identification number contains 15 digits (one too short) | N |
| 34 | EDGE | Identification number contains 17 digits (one too long) | N |
| 35 | INVALID | Letters are supplied instead of digits | N |
| 36 | INVALID | Identification number is NULL | N |
| 37 | INVALID | Identification number contains 16 characters with a space | N |

#### B2. FN_FIND_PERSON (Tests 38–44)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 38 | NORMAL | Find a person by name, regardless of letter case | Same person_id as T1 |
| 39 | NORMAL | Find a person using the 16-digit identification number | Same person_id as T1 |
| 40 | EDGE | Search name contains spaces before and after it | Same person_id as T1 |
| 41 | INVALID | Search for a name that does not exist | error -20003 |
| 42 | INVALID | Search using an unknown identification number | error -20003 |
| 43 | INVALID | Search using a name shared by several persons | error -20004 |
| 44 | INVALID | Search text is empty | error -20007 |

#### B3. FN_IS_RELATIVE_VERIFIED (Tests 45–49)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 45 | NORMAL | Visitor is a registered relative of T1 | Y |
| 46 | NORMAL | Visitor is a relative of another person (T2), not T1 | N |
| 47 | EDGE | Registered relative identification number contains surrounding spaces | Y |
| 48 | INVALID | Visitor identification number is not 16 digits | N |
| 49 | INVALID | Visitor identification number is NULL | N |

#### B4. FN_HOURS_UNCLAIMED (Tests 50–52)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 50 | NORMAL | Case was registered 30 hours ago | 30 |
| 51 | EDGE | Case has already been claimed | (null) |
| 52 | INVALID | Case does not exist | error -20003 |

#### B5. FN_FACILITY_TEXT (Tests 53–54)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 53 | NORMAL | Facility text contains a comma and the city | 1 |
| 54 | INVALID | Person does not have a forensic case | error -20003 |

### C. Notification Package Tests

#### C1. GENERATE_NOTIFICATIONS (Tests 55–64)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 55 | NORMAL | Case is 30 hours old and has 4 relatives (T1 received a fourth relative in Test 14): 4 messages created | 4 |
| 56 | NORMAL | Newly generated messages have PENDING status | 4 |
| 57 | EDGE | Running notification generation again for the same case creates no duplicate messages | 0 |
| 58 | EDGE | Person with only 2 relatives is skipped | 0 |
| 59 | EDGE | Case registered 23 hours and 59 minutes ago is not due yet | 0 |
| 60 | EDGE | Same case registered 24 hours and 1 minute ago generates messages for 3 relatives | 3 |
| 61 | NORMAL | Dispatch parameter is Y: 3 messages are marked SENT | 3 |
| 62 | NORMAL | Three messages have SENT status in the notification table | 3 |
| 63 | INVALID | Already claimed case does not receive notifications | 0 |
| 64 | INVALID | Nonexistent case creates no notifications and raises no error | 0 |

### D. Claim Procedure Tests

#### D1. SP_MARK_CLAIMED (Tests 65–75)

| # | Category | Scenario | Expected |
|---|---|---|---|
| 65 | NORMAL | Claim with NULL time: procedure returns the time used through the IN OUT parameter | 1 |
| 66 | NORMAL | Case status is updated to CLAIMED | CLAIMED |
| 67 | NORMAL | Four PENDING notifications are cancelled | 4 |
| 68 | NORMAL | No PENDING notification remains | 0 |
| 69 | EDGE | Claim a case whose messages were already SENT: nothing is cancelled | 0 |
| 70 | EDGE | Previously SENT messages remain SENT | 3 |
| 71 | INVALID | Claim time is one hour before registration time | error -20007 |
| 72 | INVALID | Refused claim leaves the case UNCLAIMED | UNCLAIMED |
| 73 | EDGE | Claim time exactly equal to registration time is allowed | CLAIMED |
| 74 | INVALID | Attempt to claim the same case twice | error -20006 |
| 75 | INVALID | Case does not exist | error -20003 |

## 4. Explanation of Test Categories

The tests are grouped into three categories:

**NORMAL:** Tests ordinary valid inputs and expected successful operations. Examples include registering a deceased person with the minimum required number of relatives and verifying a registered relative.

**EDGE:** Tests boundary conditions and business-rule limits. Examples include identification numbers with incorrect lengths, the minimum number of relatives, the 24-hour notification threshold, and claim time equal to registration time.

**INVALID:** Tests inputs or operations that must be refused. These include invalid identification numbers, duplicate records, nonexistent cases, unauthorized visitors, and invalid claim times. Where applicable, the implementation must raise the specified application error.

## 5. How Failed Transactions Are Proved to Leave Data Unchanged

Transaction rollback is verified through the following tests:

### 5.1 Registration with Only Two Relatives

The `SP_REGISTER_DECEASED` procedure requires at least three relatives.

- The test records the number of deceased-person records before registration.
- Registration is attempted with only two relatives.
- The procedure rejects the operation with error `-20005`.
- The person count is checked again.
- The expected result is that the count remains unchanged.

This proves that an invalid registration does not leave an incomplete deceased-person record.

### 5.2 Duplicate Identification Number

- A registration is attempted using an identification number that already exists.
- A new relative is inserted as part of the test scenario.
- The duplicate deceased-person registration is rejected with error `-20002`.
- The test checks whether the newly inserted relative remains in the database.
- The expected result is zero rows for that test relative.

This verifies that the failed registration does not leave an unintended relative record.

### 5.3 Failure Part-Way Through Registration

- The procedure begins registering a deceased person and inserting relatives.
- The first two relatives are inserted successfully.
- The third relative has an invalid phone number that violates the database CHECK constraint.
- The procedure raises error `-20007`.
- The procedure rolls back to the `sp_register` savepoint.
- The test verifies that neither the deceased person nor the first two relatives remain saved.

The expected result is zero saved records for the failed registration.

### 5.4 Invalid Claim Time

- A claim is attempted using a timestamp one hour before the case registration time.
- The procedure rejects the operation with error `-20007`.
- The case status is checked after the failed operation.
- The expected result is that the case remains `UNCLAIMED`.

This verifies that a rejected claim does not incorrectly change the case status.

## 6. Final Phase V Test Results

The final successful execution produced the following results:

| Result | Number of Tests |
|---|---:|
| PASS | 75 |
| FAIL | 0 |
| TOTAL | 75 |

All 75 test cases passed their expected results.

### 6.1 Compilation Audit

The compilation audit confirmed that all 12 PL/SQL objects were valid.

| Object Type | Number of Valid Objects |
|---|---:|
| Functions | 5 |
| Packages (specification and body) | 3 |
| Procedures | 4 |
| TOTAL | 12 |

The database reported zero compilation errors.

### 6.2 Final Database Verification After Cleanup

Temporary test records were removed after testing. The following actual project data remained:

| Database Table | Remaining Records |
|---|---:|
| DECEASED_PERSON | 1,189 |
| FORENSIC_CASE | 1,189 |
| RELATIVE | 3,775 |
| FACILITY | 8 |

The verification query also confirmed that zero temporary deceased-person records remained.

The `TEST_LOG` table was preserved and contained 75 PASS records and zero FAIL records.

## 7. Conclusion

The Phase V testing successfully verified the KinTrace PL/SQL implementation through 75 test cases.

The tests covered five functions, three stored procedures, notification generation, and claim processing. They verified normal operations, boundary conditions, invalid inputs, duplicate prevention, relative verification, notification handling, and transaction rollback.

All 75 tests passed, and all 12 PL/SQL objects were valid with zero compilation errors.

After testing, temporary test data was cleaned up while the actual KinTrace project data and test log were preserved.

**Final outcome: 75 PASS, 0 FAIL.**

The Phase V PL/SQL implementation successfully passed the planned functional tests and compilation validation.