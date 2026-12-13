-- ============================================================================
-- 08_constraint_tests.sql - Task 3: constraint violation tests
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase IV)
-- Run with   : SQL*Plus from the repository root folder (spool files go to screenshots/)
-- ============================================================================

-- ---- Settings (same as Phase III) -------------------------------------------
DEFINE v_group = i
DEFINE v_sid   = 28278
DEFINE v_fname = umwariwase
DEFINE v_proj  = kintrace
DEFINE v_pdb   = '&v_group._&v_sid._&v_fname._&v_proj._db'
DEFINE v_user  = '&v_fname._admin'
DEFINE v_pwd   = '<your_password>'
-- -----------------------------------------------------------------------------
SET ECHO ON FEEDBACK ON VERIFY OFF LINESIZE 220 PAGESIZE 200 TRIMSPOOL ON SERVEROUTPUT ON SIZE UNLIMITED
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
SPOOL screenshots/04_08_constraint_tests_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 3: one rejected statement for each constraint type. Each test is expected to FAIL with the Oracle
-- error written in the comment above it. The script keeps going after an error (WHENEVER SQLERROR CONTINUE).
-- Nothing is committed: every test ends with ROLLBACK, so the loaded data is not changed.
WHENEVER SQLERROR CONTINUE

PROMPT
PROMPT == TEST 1 PRIMARY KEY: the same person/relative pair inserted twice ==
-- Expected: ORA-00001: unique constraint (...PK_DECEASED_RELATIVE) violated
INSERT INTO deceased_relative (person_id, relative_id, relationship)
SELECT person_id, relative_id, relationship FROM deceased_relative WHERE ROWNUM = 1;
ROLLBACK;

PROMPT
PROMPT == TEST 2 FOREIGN KEY: a case for a person that does not exist ==
-- Expected: ORA-02291: integrity constraint (...FK_FORENSIC_CASE_PERSON) violated - parent key not found
INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date)
VALUES (-1, (SELECT MIN(location_id) FROM location), (SELECT MIN(facility_id) FROM facility), DATE '2026-07-01');
ROLLBACK;

PROMPT
PROMPT == TEST 3 NOT NULL: a state without a name ==
-- Expected: ORA-01400: cannot insert NULL into ("...","STATE","STATE_NAME")
INSERT INTO state (state_name) VALUES (NULL);
ROLLBACK;

PROMPT
PROMPT == TEST 4 UNIQUE: a state name that already exists ==
-- Expected: ORA-00001: unique constraint (...UQ_STATE_STATE_NAME) violated
INSERT INTO state (state_name) VALUES ('JALISCO');
ROLLBACK;

PROMPT
PROMPT == TEST 5 UNIQUE: a relative with an identification number that already exists ==
-- Expected: ORA-00001: unique constraint (...UQ_RELATIVE_ID_NUMBER) violated
INSERT INTO relative (full_name, id_number, phone)
SELECT 'Test Relative', id_number, '+250780000000' FROM relative WHERE ROWNUM = 1;
ROLLBACK;

PROMPT
PROMPT == TEST 6 CHECK: gender not in the allowed list ==
-- Expected: ORA-02290: check constraint (...CK_DECEASED_PERSON_GENDER) violated
INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('Test Person', '9999999999999999', 'UNKNOWN');
ROLLBACK;

PROMPT
PROMPT == TEST 7 CHECK: identification number that is not 16 digits ==
-- Expected: ORA-02290: check constraint (...CK_DECEASED_PERSON_ID_NUMBER) violated
INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('Test Person', '12345', 'MASCULINO');
ROLLBACK;

PROMPT
PROMPT == TEST 8 CHECK: a case marked CLAIMED without a claim time ==
-- Expected: ORA-02290: check constraint (...CK_FORENSIC_CASE_CLAIM_CONSISTENCY) violated
UPDATE forensic_case SET claim_status = 'CLAIMED' WHERE case_id = (SELECT MIN(case_id) FROM forensic_case);
ROLLBACK;

PROMPT
PROMPT == TEST 9 CHECK: height typed in centimetres ==
-- Expected: ORA-02290: check constraint (...CK_DECEASED_PERSON_HEIGHT_M) violated  (or ORA-01438 for a value too large)
UPDATE deceased_person SET height_m = 9.99 WHERE person_id = (SELECT MIN(person_id) FROM deceased_person);
ROLLBACK;

PROMPT
PROMPT == TEST 10 DEFAULT: a new case without status and registration time gets the defaults ==
-- Expected: the insert WORKS; claim_status = UNCLAIMED and registered_at = now. Then it is rolled back.
INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date)
VALUES ((SELECT MIN(person_id) FROM deceased_person), (SELECT MIN(location_id) FROM location),
        (SELECT MIN(facility_id) FROM facility), DATE '2026-07-01');
SELECT case_id, claim_status, claimed_at, registered_at FROM forensic_case
WHERE  case_id = (SELECT MAX(case_id) FROM forensic_case);
ROLLBACK;

PROMPT
PROMPT == Status of all constraints of the project tables (name, type, table, status, validated) ==
COLUMN constraint_name FORMAT A42
COLUMN table_name FORMAT A20
SELECT constraint_name, constraint_type, table_name, status, validated, delete_rule
FROM   user_constraints
WHERE  table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')
ORDER  BY table_name, constraint_type, constraint_name;
SPOOL OFF
