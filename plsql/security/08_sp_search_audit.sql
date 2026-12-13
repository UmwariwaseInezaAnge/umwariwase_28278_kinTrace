-- ============================================================================
-- 08_sp_search_audit.sql - Task 6: the only dynamic SQL, protected against SQL injection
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
SPOOL screenshots/06_08_sp_search_audit_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_search_audit (
  p_db_user     IN  audit_log.db_user%TYPE,
  p_result      IN  audit_log.result%TYPE DEFAULT NULL,
  p_sort_column IN  VARCHAR2              DEFAULT 'ACTION_TIME',
  p_rows        OUT SYS_REFCURSOR
) IS
  -- Auditor search. This is the ONE place in KinTrace where SQL is built as text, because a column name
  -- (ORDER BY) cannot be a bind variable. SQL injection protection:
  --   1. values (user, result) are BIND VARIABLES, never joined into the text;
  --   2. the sort column must be in a fixed white list, and is checked again with DBMS_ASSERT.
  v_sort VARCHAR2(30) := UPPER(TRIM(p_sort_column));
  v_sql  VARCHAR2(1000);
BEGIN
  IF v_sort IS NULL OR v_sort NOT IN ('ACTION_TIME', 'DB_USER', 'TABLE_NAME', 'OPERATION', 'RESULT') THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_rules.c_err_sort, 'Invalid sort column. Allowed: ACTION_TIME, DB_USER, TABLE_NAME, OPERATION, RESULT.');
  END IF;
  v_sql := 'SELECT audit_id, db_user, action_time, table_name, operation, result, reason, rows_affected '
        || 'FROM audit_log WHERE db_user = :1 AND (:2 IS NULL OR result = :3) '
        || 'ORDER BY ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_sort);
  OPEN p_rows FOR v_sql USING UPPER(p_db_user), p_result, p_result;
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'sp_search_audit failed: ' || SQLERRM);
END sp_search_audit;
/
SHOW ERRORS

SPOOL OFF
