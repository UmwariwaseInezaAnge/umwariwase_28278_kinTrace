-- ============================================================================
-- 03_fn_day_status.sql - Task 2: is the day a weekday or a holiday?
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
SPOOL screenshots/06_03_fn_day_status_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_day_status (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2 IS
  -- Task 2. Says whether changes are allowed on a day:
  --   'HOLIDAY'  the date is in the HOLIDAYS table            (changes refused)
  --   'WEEKDAY'  Monday to Friday                              (changes refused)
  --   'ALLOWED'  Saturday or Sunday that is not a holiday      (changes allowed)
  -- A holiday is checked first because it is the more specific reason. With no date, "today" is used
  -- (or the session's test date, see pkg_kintrace_rules).
  v_day DATE := TRUNC(NVL(p_date, pkg_kintrace_rules.effective_date));
BEGIN
  IF pkg_kintrace_rules.holiday_name(v_day) IS NOT NULL THEN
    RETURN 'HOLIDAY';
  END IF;
  -- TRUNC(date, 'IW') is the Monday of that week whatever the language settings, so 0..4 = Monday..Friday.
  IF v_day - TRUNC(v_day, 'IW') < 5 THEN
    RETURN 'WEEKDAY';
  END IF;
  RETURN 'ALLOWED';
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'fn_day_status failed: ' || SQLERRM);
END fn_day_status;
/
SHOW ERRORS
SELECT fn_day_status(DATE '2026-12-14') AS monday, fn_day_status(DATE '2026-12-13') AS sunday, fn_day_status(DATE '2026-12-26') AS boxing_day, fn_day_status AS today FROM dual;

SPOOL OFF
