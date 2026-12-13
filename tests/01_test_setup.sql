-- ============================================================================
-- 01_test_setup.sql - test log table, helper procedure and test data
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase V)
-- Run with   : SQL*Plus from the repository root folder (spool files go to screenshots/)
-- ============================================================================

-- ---- Settings (same as Phase III and IV) ------------------------------------
DEFINE v_group = i
DEFINE v_sid   = 28278
DEFINE v_fname = umwariwase
DEFINE v_proj  = kintrace
DEFINE v_pdb   = '&v_group._&v_sid._&v_fname._&v_proj._db'
DEFINE v_user  = '&v_fname._admin'
DEFINE v_pwd   = '<your_password>'
-- -----------------------------------------------------------------------------
SET ECHO ON FEEDBACK ON VERIFY OFF LINESIZE 220 PAGESIZE 200 TRIMSPOOL ON SERVEROUTPUT ON SIZE UNLIMITED SQLBLANKLINES ON
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
SPOOL screenshots/05_test_01_setup_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


-- Test infrastructure: a log table and a helper procedure that compares EXPECTED and ACTUAL and records PASS or FAIL.
BEGIN EXECUTE IMMEDIATE 'DROP TABLE test_log PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF; END;
/
CREATE TABLE test_log (
  test_no     NUMBER GENERATED ALWAYS AS IDENTITY,
  subprogram  VARCHAR2(40)   NOT NULL,
  category    VARCHAR2(10)   NOT NULL,   -- NORMAL, EDGE or INVALID
  scenario    VARCHAR2(200)  NOT NULL,
  expected    VARCHAR2(300),
  actual      VARCHAR2(300),
  result      VARCHAR2(4)    NOT NULL,
  tested_at   TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
) TABLESPACE &v_proj._data;

CREATE OR REPLACE PROCEDURE sp_test_record (
  p_subprogram IN VARCHAR2, p_category IN VARCHAR2, p_scenario IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;   -- the log survives even when a test rolls back the main transaction
BEGIN
  INSERT INTO test_log (subprogram, category, scenario, expected, actual, result)
  VALUES (p_subprogram, p_category, p_scenario, p_expected, p_actual,
          CASE WHEN p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN 'PASS' ELSE 'FAIL' END);
  COMMIT;
END sp_test_record;
/
SHOW ERRORS

-- Test data (typed directly, all identification numbers start with 88888888888888 so they are easy to remove).
-- T1 3 relatives, registered 30 hours ago (due for notification)      T2 only 2 relatives, 30 hours ago
-- T3 already claimed, 2 hours ago                                      T4 3 relatives, registered 23 h 59 min ago (not yet due)
DECLARE
  v_loc  location.location_id%TYPE;
  v_fac  facility.facility_id%TYPE;
  PROCEDURE mk (p_name VARCHAR2, p_id VARCHAR2, p_hours_ago NUMBER, p_minutes_ago NUMBER, p_claimed BOOLEAN, p_rel_prefix VARCHAR2, p_rel_count NUMBER) IS
    v_person deceased_person.person_id%TYPE;
    v_case   forensic_case.case_id%TYPE;
    v_rel    relative.relative_id%TYPE;
    v_reg    TIMESTAMP := SYSTIMESTAMP - NUMTODSINTERVAL(p_hours_ago, 'HOUR') - NUMTODSINTERVAL(p_minutes_ago, 'MINUTE');
    v_status forensic_case.claim_status%TYPE := CASE WHEN p_claimed THEN 'CLAIMED' ELSE 'UNCLAIMED' END;
    v_claim  forensic_case.claimed_at%TYPE   := CASE WHEN p_claimed THEN SYSTIMESTAMP END;
  BEGIN
    INSERT INTO deceased_person (full_name, id_number, gender) VALUES (p_name, p_id, 'MASCULINO') RETURNING person_id INTO v_person;
    INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date, registered_at, claim_status, claimed_at)
    VALUES (v_person, v_loc, v_fac, TRUNC(SYSDATE), v_reg, v_status, v_claim);
    FOR k IN 1 .. p_rel_count LOOP
      INSERT INTO relative (full_name, id_number, phone) VALUES ('Test Relative ' || p_rel_prefix || k, '88888888888888' || p_rel_prefix || k, '+25078000' || p_rel_prefix || k || '00')
      RETURNING relative_id INTO v_rel;
      INSERT INTO deceased_relative (person_id, relative_id, relationship) VALUES (v_person, v_rel, CASE k WHEN 1 THEN 'PARENT' WHEN 2 THEN 'SPOUSE' ELSE 'SIBLING' END);
    END LOOP;
  END mk;
BEGIN
  SELECT MIN(location_id) INTO v_loc FROM location;
  SELECT MIN(facility_id) INTO v_fac FROM facility;
  mk('Zzyx Testfirst',  '8888888888888801', 30, 0, FALSE, '1', 3);
  mk('Zzyx Testsecond', '8888888888888802', 30, 0, FALSE, '2', 2);
  mk('Zzyx Testthird',  '8888888888888803',  2, 0, TRUE,  '3', 3);
  mk('Zzyx Testfourth', '8888888888888804', 23, 59, FALSE, '4', 3);
  COMMIT;
END;
/
SELECT p.full_name, p.id_number, (SELECT COUNT(*) FROM deceased_relative dr WHERE dr.person_id = p.person_id) AS relatives,
       fc.claim_status, fc.registered_at
FROM   deceased_person p JOIN forensic_case fc ON fc.person_id = p.person_id
WHERE  p.id_number LIKE '88888888888888%' ORDER BY p.id_number;

SPOOL OFF
