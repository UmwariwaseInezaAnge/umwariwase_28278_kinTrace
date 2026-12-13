-- ============================================================================
-- 04_sp_audit_log.sql - Task 4: logging in an autonomous transaction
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
SPOOL screenshots/06_04_sp_audit_log_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_audit_log (
  p_table     IN  audit_log.table_name%TYPE,
  p_operation IN  audit_log.operation%TYPE,
  p_result    IN  audit_log.result%TYPE,
  p_reason    IN  audit_log.reason%TYPE,
  p_rule_date IN  audit_log.rule_date%TYPE,
  p_audit_id  OUT audit_log.audit_id%TYPE
) IS
  -- Task 4. Writes ONE audit row in its OWN transaction (AUTONOMOUS_TRANSACTION). When a trigger refuses a change,
  -- the change is rolled back, but this row has already been committed separately, so a DENIED attempt is never lost.
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO audit_log (db_user, os_user, host, table_name, operation, result, reason, rule_date)
  VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), SYS_CONTEXT('USERENV', 'OS_USER'), SYS_CONTEXT('USERENV', 'HOST'),
          p_table, p_operation, p_result, SUBSTR(p_reason, 1, 200), p_rule_date)
  RETURNING audit_id INTO p_audit_id;
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    p_audit_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_rules.c_err_audit, 'The audit log is not available: ' || SQLERRM);
END sp_audit_log;
/
SHOW ERRORS
CREATE OR REPLACE PROCEDURE sp_audit_set_rows (
  p_audit_id IN audit_log.audit_id%TYPE,
  p_rows     IN audit_log.rows_affected%TYPE
) IS
  -- Adds the number of rows changed to an audit row (used by the compound trigger after the statement).
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  UPDATE audit_log SET rows_affected = p_rows WHERE audit_id = p_audit_id;
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(pkg_kintrace_rules.c_err_audit, 'The audit log is not available: ' || SQLERRM);
END sp_audit_set_rows;
/
SHOW ERRORS

SPOOL OFF
