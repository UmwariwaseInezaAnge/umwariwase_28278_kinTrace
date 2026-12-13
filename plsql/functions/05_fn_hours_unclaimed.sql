-- ============================================================================
-- 05_fn_hours_unclaimed.sql - CALCULATE how long a body has been unclaimed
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
SPOOL screenshots/05_05_fn_hours_unclaimed_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_hours_unclaimed (p_case_id IN forensic_case.case_id%TYPE) RETURN NUMBER IS
  -- Hours since registration for an unclaimed case; NULL when the case is already claimed.
  -- Used for the 24-hour rule and in reports.
  v_status forensic_case.claim_status%TYPE;
  v_reg    forensic_case.registered_at%TYPE;
BEGIN
  SELECT claim_status, registered_at INTO v_status, v_reg FROM forensic_case WHERE case_id = p_case_id;
  IF v_status = pkg_kintrace_config.c_status_claimed THEN
    RETURN NULL;
  END IF;
  RETURN ROUND((SYSDATE - CAST(v_reg AS DATE)) * 24, 2);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_not_found, 'Case ' || p_case_id || ' does not exist.');
END fn_hours_unclaimed;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('fn_hours_unclaimed') ORDER BY object_type;

SPOOL OFF
