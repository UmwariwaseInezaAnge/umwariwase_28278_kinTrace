
-- ============================================================================
-- 05A_final_test_report.sql
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase V)
-- Run with   : SQL Developer using F5 (Run Script)
-- Connection : kintrace_admin
-- ============================================================================

SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 220
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED

PROMPT
PROMPT ============================================================
PROMPT PHASE V - FINAL TEST REPORT
PROMPT ============================================================

PROMPT == Environment check ==

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT
PROMPT == Overall test summary ==

SELECT COUNT(*) AS total_tests,
       SUM(CASE WHEN result = 'PASS' THEN 1 ELSE 0 END) AS passed,
       SUM(CASE WHEN result = 'FAIL' THEN 1 ELSE 0 END) AS failed
FROM test_log;

PROMPT
PROMPT == Test report: totals by category and result ==

SELECT category,
       result,
       COUNT(*) AS tests
FROM test_log
GROUP BY category, result
ORDER BY category, result;

PROMPT
PROMPT == Test report: totals by subprogram ==

SELECT subprogram,
       COUNT(*) AS tests,
       SUM(CASE WHEN result = 'PASS' THEN 1 ELSE 0 END) AS passed,
       SUM(CASE WHEN result = 'FAIL' THEN 1 ELSE 0 END) AS failed
FROM test_log
GROUP BY subprogram
ORDER BY subprogram;

PROMPT
PROMPT == Failed tests (expected: none) ==

SELECT test_no,
       subprogram,
       scenario,
       expected,
       actual
FROM test_log
WHERE result = 'FAIL'
ORDER BY test_no;

PROMPT
PROMPT == Full record: expected versus actual for every test ==

SELECT test_no,
       subprogram,
       category,
       scenario,
       expected,
       actual,
       result
FROM test_log
ORDER BY test_no;

PROMPT
PROMPT == Compilation proof: every object is VALID ==

SELECT object_name,
       object_type,
       status
FROM user_objects
WHERE object_type IN ('PACKAGE', 'PACKAGE BODY', 'PROCEDURE', 'FUNCTION')
  AND object_name NOT LIKE 'SP_TEST%'
ORDER BY object_type, object_name;

PROMPT
PROMPT == Compilation errors (expected: no rows) ==

SELECT name,
       type,
       line,
       text
FROM user_errors
ORDER BY name, sequence;

PROMPT
PROMPT ============================================================
PROMPT FINAL TEST REPORT FINISHED - NO DATA DELETED
PROMPT ============================================================



SELECT id_number, full_name
FROM deceased_person
WHERE id_number LIKE '88888888888888%'
ORDER BY id_number;

SET SERVEROUTPUT ON
SET FEEDBACK ON

PROMPT ==========================================
PROMPT KINTRACE - PHASE V TEST DATA CLEANUP
PROMPT ==========================================

-- 1. Count temporary deceased-person records
SELECT COUNT(*) AS TEST_PERSONS_BEFORE
FROM deceased_person
WHERE id_number LIKE '88888888888888%';

-- 2. Delete their forensic cases
DELETE FROM forensic_case
WHERE person_id IN (
    SELECT person_id
    FROM deceased_person
    WHERE id_number LIKE '88888888888888%'
);

-- 3. Delete temporary deceased persons
DELETE FROM deceased_person
WHERE id_number LIKE '88888888888888%';

-- 4. Delete temporary relatives
DELETE FROM relative
WHERE id_number LIKE '88888888888888%';

-- 5. Commit cleanup
COMMIT;

PROMPT ==========================================
PROMPT VERIFYING CLEANUP
PROMPT ==========================================

-- Check temporary deceased persons
SELECT id_number, full_name
FROM deceased_person
WHERE id_number LIKE '88888888888888%';

-- Check temporary relatives
SELECT id_number, full_name
FROM relative
WHERE id_number LIKE '88888888888888%';

PROMPT ==========================================
PROMPT CLEANUP SCRIPT FINISHED
PROMPT ==========================================


-- Confirm temporary test records are gone
SELECT COUNT(*) AS REMAINING_TEST_PERSONS
FROM deceased_person
WHERE id_number LIKE '88888888888888%';

-- Confirm test results are preserved
SELECT
    result,
    COUNT(*) AS TOTAL
FROM test_log
GROUP BY result
ORDER BY result;

-- Confirm real project data remains
SELECT
    (SELECT COUNT(*) FROM deceased_person) AS DECEASED_PERSONS,
    (SELECT COUNT(*) FROM forensic_case) AS FORENSIC_CASES,
    (SELECT COUNT(*) FROM relative) AS RELATIVES,
    (SELECT COUNT(*) FROM facility) AS FACILITIES
FROM dual;