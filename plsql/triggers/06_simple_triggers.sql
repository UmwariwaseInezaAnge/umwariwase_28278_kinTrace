-- ============================================================================
-- 06_simple_triggers.sql - Task 3: five simple statement-level triggers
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
SPOOL screenshots/06_06_simple_triggers_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE TRIGGER trg_deceased_person_rules
BEFORE INSERT OR UPDATE OR DELETE ON deceased_person
DECLARE
  -- Simple (statement-level) trigger: runs once for the whole statement, before any row is touched.
  v_op       VARCHAR2(10);
  v_audit_id audit_log.audit_id%TYPE;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  sp_enforce_rule('DECEASED_PERSON', v_op, v_audit_id);
END trg_deceased_person_rules;
/
SHOW ERRORS
CREATE OR REPLACE TRIGGER trg_relative_rules
BEFORE INSERT OR UPDATE OR DELETE ON relative
DECLARE
  -- Simple (statement-level) trigger: runs once for the whole statement, before any row is touched.
  v_op       VARCHAR2(10);
  v_audit_id audit_log.audit_id%TYPE;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  sp_enforce_rule('RELATIVE', v_op, v_audit_id);
END trg_relative_rules;
/
SHOW ERRORS
CREATE OR REPLACE TRIGGER trg_deceased_relative_rules
BEFORE INSERT OR UPDATE OR DELETE ON deceased_relative
DECLARE
  -- Simple (statement-level) trigger: runs once for the whole statement, before any row is touched.
  v_op       VARCHAR2(10);
  v_audit_id audit_log.audit_id%TYPE;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  sp_enforce_rule('DECEASED_RELATIVE', v_op, v_audit_id);
END trg_deceased_relative_rules;
/
SHOW ERRORS
CREATE OR REPLACE TRIGGER trg_identifying_mark_rules
BEFORE INSERT OR UPDATE OR DELETE ON identifying_mark
DECLARE
  -- Simple (statement-level) trigger: runs once for the whole statement, before any row is touched.
  v_op       VARCHAR2(10);
  v_audit_id audit_log.audit_id%TYPE;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  sp_enforce_rule('IDENTIFYING_MARK', v_op, v_audit_id);
END trg_identifying_mark_rules;
/
SHOW ERRORS
CREATE OR REPLACE TRIGGER trg_belonging_rules
BEFORE INSERT OR UPDATE OR DELETE ON belonging
DECLARE
  -- Simple (statement-level) trigger: runs once for the whole statement, before any row is touched.
  v_op       VARCHAR2(10);
  v_audit_id audit_log.audit_id%TYPE;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  sp_enforce_rule('BELONGING', v_op, v_audit_id);
END trg_belonging_rules;
/
SHOW ERRORS
SELECT trigger_name, table_name, trigger_type, triggering_event, status FROM user_triggers ORDER BY table_name;

SPOOL OFF
