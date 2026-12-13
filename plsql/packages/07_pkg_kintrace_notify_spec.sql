-- ============================================================================
-- 07_pkg_kintrace_notify_spec.sql - package specification (public part)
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
SPOOL screenshots/05_07_pkg_notify_spec_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PACKAGE pkg_kintrace_notify AS
  -- Everything about automatic notification of relatives. Only the two procedures below are public.
  -- The helper build_message is PRIVATE (declared only in the body): nobody outside the package can call it.

  -- Creates notifications for every relative of every unclaimed case older than 24 hours
  -- (p_case_id = NULL means all cases). p_dispatch = 'Y' also marks them SENT (simulated sending).
  PROCEDURE generate_notifications (
    p_case_id  IN  forensic_case.case_id%TYPE DEFAULT NULL,
    p_dispatch IN  VARCHAR2                   DEFAULT 'N',
    p_created  OUT PLS_INTEGER,
    p_sent     OUT PLS_INTEGER);

  -- Cancels the PENDING notifications of a case (used when the body is claimed). Does not commit.
  PROCEDURE cancel_pending (
    p_case_id   IN  forensic_case.case_id%TYPE,
    p_cancelled OUT PLS_INTEGER);
END pkg_kintrace_notify;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('pkg_kintrace_notify') ORDER BY object_type;

SPOOL OFF
