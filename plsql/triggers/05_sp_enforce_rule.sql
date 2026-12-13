-- ============================================================================
-- 05_sp_enforce_rule.sql - applies the weekday/holiday rule and logs the attempt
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
SPOOL screenshots/06_05_sp_enforce_rule_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_enforce_rule (
  p_table     IN  VARCHAR2,
  p_operation IN  VARCHAR2,
  p_audit_id  OUT audit_log.audit_id%TYPE
) IS
  -- The one place where the rule is applied. Every trigger calls it ONCE per statement.
  -- It always writes an audit row (ALLOWED or DENIED) and, when the day is forbidden, refuses the statement.
  v_date   DATE := pkg_kintrace_rules.effective_date;
  v_status VARCHAR2(10);
  v_reason audit_log.reason%TYPE;
  v_msg    VARCHAR2(500);
  v_code   PLS_INTEGER;
  v_dayname VARCHAR2(20);
BEGIN
  p_audit_id := NULL;
  v_status   := fn_day_status(v_date);
  v_dayname  := TO_CHAR(v_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH');

  IF v_status = 'ALLOWED' THEN
    v_reason := 'Weekend, not a holiday';
    IF pkg_kintrace_rules.upcoming_holiday_count(v_date) = 0 THEN
      v_reason := v_reason || ' (note: no public holiday registered for the next month)';
    END IF;
    sp_audit_log(p_table, p_operation, 'ALLOWED', v_reason, v_date, p_audit_id);   -- if logging fails the change is refused (-20103)
    RETURN;
  END IF;

  IF v_status = 'HOLIDAY' THEN
    v_code   := pkg_kintrace_rules.c_err_holiday;
    v_reason := 'HOLIDAY: ' || pkg_kintrace_rules.holiday_name(v_date);
    v_msg    := 'DENIED: ' || p_operation || ' on ' || p_table || ' is not allowed on public holidays. '
                || TO_CHAR(v_date, 'YYYY-MM-DD') || ' is ' || pkg_kintrace_rules.holiday_name(v_date)
                || '. Please try again on a weekend that is not a holiday.';
  ELSE
    v_code   := pkg_kintrace_rules.c_err_weekday;
    v_reason := 'WEEKDAY: ' || v_dayname;
    v_msg    := 'DENIED: ' || p_operation || ' on ' || p_table || ' is not allowed on weekdays (Monday to Friday). '
                || TO_CHAR(v_date, 'YYYY-MM-DD') || ' is a ' || v_dayname
                || '. Please try again on a weekend that is not a holiday.';
  END IF;

  BEGIN
    sp_audit_log(p_table, p_operation, 'DENIED', v_reason, v_date, p_audit_id);
  EXCEPTION
    WHEN OTHERS THEN
      NULL;   -- the change is refused even if the audit log is unavailable
  END;
  RAISE_APPLICATION_ERROR(v_code, v_msg);
END sp_enforce_rule;
/
SHOW ERRORS

SPOOL OFF
