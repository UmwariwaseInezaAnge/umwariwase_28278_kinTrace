-- ============================================================================
-- 06_test_rules.sql - weekday and holiday rule, triggers and audit log
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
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
SPOOL screenshots/06_test_rules_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


-- Test log (shared with the Phase V tests; created only when it does not exist yet)
BEGIN
  EXECUTE IMMEDIATE 'CREATE TABLE test_log (test_no NUMBER GENERATED ALWAYS AS IDENTITY, subprogram VARCHAR2(40) NOT NULL, category VARCHAR2(10) NOT NULL, '
    || 'scenario VARCHAR2(200) NOT NULL, expected VARCHAR2(300), actual VARCHAR2(300), result VARCHAR2(4) NOT NULL, tested_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -955 THEN RAISE; END IF;
END;
/
CREATE OR REPLACE PROCEDURE sp_test_record (
  p_subprogram IN VARCHAR2, p_category IN VARCHAR2, p_scenario IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO test_log (subprogram, category, scenario, expected, actual, result)
  VALUES (p_subprogram, p_category, p_scenario, p_expected, p_actual,
          CASE WHEN p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN 'PASS' ELSE 'FAIL' END);
  COMMIT;
END sp_test_record;
/
SHOW ERRORS

PROMPT == The rule is tested with a PRETEND DATE set for this session only (pkg_kintrace_rules.set_test_date) ==
PROMPT == so weekends and holidays can be tested on any normal day. Every change is rolled back after the test. ==
VARIABLE v_start NUMBER
EXEC SELECT NVL(MAX(audit_id), 0) INTO :v_start FROM audit_log;

DECLARE
  v_act VARCHAR2(300);
  v_msg VARCHAR2(600);
  v_start NUMBER := :v_start;

  PROCEDURE attempt (p_label IN VARCHAR2, p_cat IN VARCHAR2, p_date IN DATE, p_sql IN VARCHAR2, p_expected IN VARCHAR2) IS
  BEGIN
    pkg_kintrace_rules.set_test_date(p_date);
    BEGIN
      EXECUTE IMMEDIATE p_sql;
      sp_test_record('rule', p_cat, p_label || ' [' || TO_CHAR(p_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') || ']', p_expected, 'OK');
    EXCEPTION WHEN OTHERS THEN
      sp_test_record('rule', p_cat, p_label || ' [' || TO_CHAR(p_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') || ']', p_expected, TO_CHAR(SQLCODE));
    END;
    ROLLBACK;     -- undo the change; the audit row was committed separately and stays
  END attempt;

  FUNCTION message_of (p_date IN DATE, p_sql IN VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    pkg_kintrace_rules.set_test_date(p_date);
    EXECUTE IMMEDIATE p_sql;
    ROLLBACK;
    RETURN 'no error';
  EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    RETURN SQLERRM;
  END message_of;
BEGIN
  attempt('INSERT on a weekday (Friday) is denied', 'NORMAL', DATE '2026-12-11', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', '-20101');
  attempt('UPDATE on a weekday (Monday) is denied', 'NORMAL', DATE '2026-12-14', q'[UPDATE deceased_person SET gender = gender WHERE id_number = '7777777777777701']', '-20101');
  attempt('DELETE on a weekday (Wednesday) is denied', 'NORMAL', DATE '2026-12-16', q'[DELETE FROM deceased_person WHERE id_number = '7777777777777701']', '-20101');
  attempt('INSERT on a weekend (Sunday) is allowed', 'NORMAL', DATE '2026-12-13', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', 'OK');
  attempt('INSERT on a holiday that is a Saturday (Boxing Day) is denied as HOLIDAY', 'NORMAL', DATE '2026-12-26', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', '-20102');
  attempt('INSERT on a holiday that is a Friday (Christmas Day) is denied as HOLIDAY', 'EDGE', DATE '2026-12-25', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', '-20102');
  attempt('INSERT on a holiday that is a Monday (compensation day) is denied (relative)', 'EDGE', DATE '2026-12-28', q'[INSERT INTO relative (full_name, id_number, phone) VALUES ('P6 Rel', '7777777777777711', '+250780000000')]', '-20102');
  attempt('Year boundary: 1 January 2027 (holiday, Friday) is denied', 'EDGE', DATE '2027-01-01', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', '-20102');
  attempt('Year boundary: 3 January 2027 (Sunday, not a holiday) is allowed', 'EDGE', DATE '2027-01-03', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]', 'OK');
  attempt('Compound trigger: UPDATE of FORENSIC_CASE on a weekday is denied', 'NORMAL', DATE '2026-12-14', q'[UPDATE forensic_case SET claim_status = claim_status WHERE ROWNUM <= 3]', '-20101');
  attempt('Compound trigger: UPDATE of 3 rows of FORENSIC_CASE on a Sunday is allowed', 'NORMAL', DATE '2026-12-13', q'[UPDATE forensic_case SET claim_status = claim_status WHERE ROWNUM <= 3]', 'OK');
  attempt('Simple trigger on RELATIVE: weekday denied even when 0 rows match', 'EDGE', DATE '2026-12-15', q'[DELETE FROM relative WHERE 1 = 0]', '-20101');
  attempt('Simple trigger on DECEASED_RELATIVE: weekday denied', 'NORMAL', DATE '2026-12-15', q'[DELETE FROM deceased_relative WHERE 1 = 0]', '-20101');
  attempt('Simple trigger on IDENTIFYING_MARK: weekday denied', 'NORMAL', DATE '2026-12-15', q'[DELETE FROM identifying_mark WHERE 1 = 0]', '-20101');
  attempt('Simple trigger on BELONGING: weekday denied', 'NORMAL', DATE '2026-12-15', q'[DELETE FROM belonging WHERE 1 = 0]', '-20101');

  pkg_kintrace_rules.clear_test_date;

  -- The message shown to the user must be clear
  v_msg := message_of(DATE '2026-12-11', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]');
  sp_test_record('rule', 'NORMAL', 'Weekday message names the operation, the table and the rule', '1', CASE WHEN v_msg LIKE '%DENIED: INSERT on DECEASED_PERSON is not allowed on weekdays (Monday to Friday)%' THEN '1' ELSE '0' END);
  sp_test_record('rule', 'NORMAL', 'Weekday message tells the user what to do', '1', CASE WHEN v_msg LIKE '%try again on a weekend%' THEN '1' ELSE '0' END);
  v_msg := message_of(DATE '2026-12-26', q'[INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('P6 Test', '7777777777777701', 'MASCULINO')]');
  sp_test_record('rule', 'NORMAL', 'Holiday message names the holiday', '1', CASE WHEN v_msg LIKE '%Boxing Day%' AND v_msg LIKE '%public holidays%' THEN '1' ELSE '0' END);
  pkg_kintrace_rules.clear_test_date;

  -- Every attempt is in the audit log with the user's name
  SELECT TO_CHAR(fn_day_status(DATE '2026-12-14')) INTO v_act FROM dual;
  sp_test_record('rule', 'NORMAL', 'fn_day_status: Monday', 'WEEKDAY', v_act);
  SELECT TO_CHAR(fn_day_status(DATE '2026-12-13')) INTO v_act FROM dual;
  sp_test_record('rule', 'NORMAL', 'fn_day_status: Sunday that is not a holiday', 'ALLOWED', v_act);
  SELECT TO_CHAR(fn_day_status(DATE '2026-12-26')) INTO v_act FROM dual;
  sp_test_record('rule', 'NORMAL', 'fn_day_status: Saturday that is a holiday (Boxing Day)', 'HOLIDAY', v_act);
  SELECT TO_CHAR(fn_day_status(DATE '2026-12-25')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'fn_day_status: Friday that is a holiday returns HOLIDAY (more specific than WEEKDAY)', 'HOLIDAY', v_act);
  SELECT TO_CHAR(fn_day_status(DATE '2026-12-31')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'fn_day_status: 31 December 2026 (Thursday) is a weekday', 'WEEKDAY', v_act);
  SELECT TO_CHAR(fn_day_status(DATE '2027-01-03')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'fn_day_status: 3 January 2027 (Sunday) is allowed', 'ALLOWED', v_act);
  SELECT TO_CHAR(fn_day_status(TO_DATE('2026-12-26 23:59:59','YYYY-MM-DD HH24:MI:SS'))) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'fn_day_status: a time of day does not matter', 'HOLIDAY', v_act);
  SELECT TO_CHAR(pkg_kintrace_rules.upcoming_holiday_count(DATE '2026-12-12')) INTO v_act FROM dual;
  sp_test_record('rule', 'NORMAL', 'Upcoming month from 12 December 2026 holds 5 holidays (25, 26, 28 Dec, 1, 2 Jan)', '5', v_act);
  SELECT TO_CHAR(pkg_kintrace_rules.upcoming_holiday_count(DATE '2026-12-31')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'End of year: upcoming month from 31 December 2026 reaches January 2027 (2 holidays)', '2', v_act);
  SELECT TO_CHAR(pkg_kintrace_rules.upcoming_holiday_count(DATE '2027-02-02')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'A month without holidays: from 2 February 2027 there are none', '0', v_act);
  SELECT TO_CHAR(pkg_kintrace_rules.upcoming_holiday_count(DATE '2027-01-31')) INTO v_act FROM dual;
  sp_test_record('rule', 'EDGE', 'End of month: from 31 January 2027 the window ends on 28 February', '0', v_act);
  SELECT TO_CHAR(COUNT(*)) INTO v_act FROM audit_log WHERE audit_id > v_start AND db_user = SYS_CONTEXT('USERENV', 'SESSION_USER');
  sp_test_record('audit', 'NORMAL', 'All 15 attempts are in the audit log with the session user name ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ' (plus the 2 message tests = ' || '17' || ')', '17', v_act);
  SELECT TO_CHAR(COUNT(*)) INTO v_act FROM audit_log WHERE audit_id > v_start AND result = 'DENIED' AND reason LIKE 'WEEKDAY:%';
  sp_test_record('audit', 'NORMAL', 'DENIED rows with reason WEEKDAY', '9', v_act);
  SELECT TO_CHAR(COUNT(*)) INTO v_act FROM audit_log WHERE audit_id > v_start AND result = 'DENIED' AND reason LIKE 'HOLIDAY:%';
  sp_test_record('audit', 'NORMAL', 'DENIED rows with reason HOLIDAY', '5', v_act);
  SELECT TO_CHAR(COUNT(*)) INTO v_act FROM audit_log WHERE audit_id > v_start AND result = 'ALLOWED';
  sp_test_record('audit', 'NORMAL', 'ALLOWED rows', '3', v_act);
  SELECT TO_CHAR(rows_affected) INTO v_act FROM audit_log WHERE audit_id > v_start AND table_name = 'FORENSIC_CASE' AND result = 'ALLOWED';
  sp_test_record('audit', 'NORMAL', 'Compound trigger completed the audit row with the number of rows changed', '3', v_act);
  SELECT TO_CHAR(COUNT(*)) INTO v_act FROM deceased_person WHERE id_number LIKE '77777777777777%';
  sp_test_record('rule', 'NORMAL', 'No test data was left in the table (all changes rolled back)', '0', v_act);
END;
/
PROMPT == Test report ==
SELECT category, result, COUNT(*) AS tests FROM test_log WHERE subprogram IN ('rule','audit') GROUP BY category, result ORDER BY category, result;
SELECT test_no, category, scenario, expected, actual, result FROM test_log WHERE subprogram IN ('rule','audit') ORDER BY test_no;
PROMPT == Audit log rows written by this test (every attempt, allowed or denied) ==
COLUMN db_user FORMAT A16
COLUMN reason FORMAT A48
SELECT audit_id, db_user, TO_CHAR(action_time,'YYYY-MM-DD HH24:MI:SS') AS action_time, table_name, operation, result, reason, rows_affected, rule_date
FROM   audit_log WHERE audit_id > :v_start ORDER BY audit_id;

SPOOL OFF
