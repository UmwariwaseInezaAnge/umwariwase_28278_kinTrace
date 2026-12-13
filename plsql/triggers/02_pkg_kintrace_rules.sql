-- ============================================================================
-- 02_pkg_kintrace_rules.sql - rule package: test date, holiday lookup, upcoming month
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
SPOOL screenshots/06_02_pkg_rules_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PACKAGE pkg_kintrace_rules AS
  -- Business rule: no INSERT, UPDATE or DELETE on weekdays or on public holidays.
  c_err_weekday CONSTANT PLS_INTEGER := -20101;   -- change refused: weekday
  c_err_holiday CONSTANT PLS_INTEGER := -20102;   -- change refused: public holiday
  c_err_audit   CONSTANT PLS_INTEGER := -20103;   -- audit log not available
  c_err_sort    CONSTANT PLS_INTEGER := -20105;   -- invalid sort column (SQL injection protection)

  -- Test date. The rule depends on today's date, so to test weekend and holiday behaviour on a normal weekday
  -- the owner sets a pretend date for ONE SESSION only. EXECUTE on this package is NOT granted to any role, so
  -- employees, visitors and auditors cannot use it to escape the rule.
  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
  FUNCTION  effective_date RETURN DATE;                         -- the test date if set, otherwise today (no time)

  -- Name of the holiday on a date, or NULL.
  FUNCTION  holiday_name (p_date IN DATE) RETURN holidays.holiday_name%TYPE;
  -- Number of holidays in the UPCOMING MONTH: from p_date to the same day one month later (ADD_MONTHS).
  FUNCTION  upcoming_holiday_count (p_date IN DATE) RETURN PLS_INTEGER;
END pkg_kintrace_rules;
/
SHOW ERRORS
CREATE OR REPLACE PACKAGE BODY pkg_kintrace_rules AS
  g_test_date DATE := NULL;                       -- session-private (each session has its own copy)

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    g_test_date := TRUNC(p_date);
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  FUNCTION effective_date RETURN DATE IS
  BEGIN
    RETURN TRUNC(NVL(g_test_date, SYSDATE));
  END effective_date;

  FUNCTION holiday_name (p_date IN DATE) RETURN holidays.holiday_name%TYPE IS
    v_name holidays.holiday_name%TYPE;
  BEGIN
    SELECT holiday_name INTO v_name FROM holidays WHERE holiday_date = TRUNC(p_date);
    RETURN v_name;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END holiday_name;

  FUNCTION upcoming_holiday_count (p_date IN DATE) RETURN PLS_INTEGER IS
    v_day DATE := TRUNC(p_date);
    v_n   PLS_INTEGER;
  BEGIN
    -- ADD_MONTHS moves to the same day of the next month, and to the last day when the next month is shorter
    -- (31 January -> 28 February). It also rolls over the year: 31 December -> 31 January of the next year.
    SELECT COUNT(*) INTO v_n FROM holidays WHERE holiday_date BETWEEN v_day AND ADD_MONTHS(v_day, 1);
    RETURN v_n;
  END upcoming_holiday_count;
END pkg_kintrace_rules;
/
SHOW ERRORS

SPOOL OFF
