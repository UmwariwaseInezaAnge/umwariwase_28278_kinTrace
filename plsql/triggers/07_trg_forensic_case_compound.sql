-- ============================================================================
-- 07_trg_forensic_case_compound.sql - Task 3: the compound trigger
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
SPOOL screenshots/06_07_compound_trigger_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE TRIGGER trg_forensic_case_rules
FOR INSERT OR UPDATE OR DELETE ON forensic_case
COMPOUND TRIGGER
  -- ONE compound trigger on the most important table. The three timing points share these variables:
  g_operation VARCHAR2(10);
  g_audit_id  audit_log.audit_id%TYPE;
  g_rows      PLS_INTEGER := 0;

  BEFORE STATEMENT IS
  BEGIN
    g_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    g_rows      := 0;
    -- Applies the rule. On a forbidden day: logs DENIED and refuses the statement. Otherwise logs ALLOWED
    -- and returns the audit id, which is kept in g_audit_id for the end of the statement.
    sp_enforce_rule('FORENSIC_CASE', g_operation, g_audit_id);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;                  -- count the rows really changed
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    IF g_audit_id IS NOT NULL THEN
      sp_audit_set_rows(g_audit_id, g_rows);   -- complete the SAME audit row with the row count
    END IF;
  END AFTER STATEMENT;
END trg_forensic_case_rules;
/
SHOW ERRORS
SELECT trigger_name, table_name, trigger_type, triggering_event, status FROM user_triggers WHERE table_name = 'FORENSIC_CASE';

SPOOL OFF
