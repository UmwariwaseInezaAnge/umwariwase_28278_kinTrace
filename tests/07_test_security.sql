-- ============================================================================
-- 07_test_security.sql - access control: visitor, employee and auditor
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
SPOOL screenshots/06_test_security_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


DEFINE v_pw_web = '<your_web_password>'
DEFINE v_pw_emp = '<your_emp_password>'
DEFINE v_pw_aud = '<your_aud_password>'
WHENEVER SQLERROR CONTINUE

PROMPT
PROMPT ===== A. THE VISITOR ACCOUNT (kt_web_user): can only run sp_verify_visitor =====
CONNECT kt_web_user/"&v_pw_web"@//localhost:1521/&v_pdb
SHOW USER
PROMPT -- expected ORA-00942: table or view does not exist (the visitor cannot even see the table)
SELECT COUNT(*) FROM umwariwase_admin.deceased_person;
PROMPT -- expected ORA-00942
INSERT INTO umwariwase_admin.deceased_person (full_name, id_number, gender) VALUES ('Hacker', '7777777777777703', 'MASCULINO');
PROMPT -- expected ORA-00942
DELETE FROM umwariwase_admin.holidays;
PROMPT -- expected ORA-00942
SELECT * FROM umwariwase_admin.audit_log;
PROMPT -- expected PLS-00201: identifier must be declared (no right to run the registration procedure)
DECLARE v_ts TIMESTAMP; v_c PLS_INTEGER;
BEGIN umwariwase_admin.sp_mark_claimed(1, v_ts, v_c); END;
/
PROMPT -- expected PLS-00201 (the visitor cannot use the test-date package to escape the rule)
BEGIN umwariwase_admin.pkg_kintrace_rules.set_test_date(DATE '2026-12-13'); END;
/
PROMPT -- ALLOWED: the one thing a visitor may do
DECLARE v_res VARCHAR2(20); v_name VARCHAR2(200); v_loc VARCHAR2(300);
BEGIN
  umwariwase_admin.sp_verify_visitor('Nobody Atall', '1234567890123456', v_res, v_name, v_loc);
  DBMS_OUTPUT.PUT_LINE('sp_verify_visitor result for an unknown name: ' || v_res);
END;
/

PROMPT
PROMPT ===== B. AN EMPLOYEE (kt_employee1): can change data, but the weekday/holiday rule applies, and cannot touch the audit or the triggers =====
CONNECT kt_employee1/"&v_pw_emp"@//localhost:1521/&v_pdb
SHOW USER
SELECT umwariwase_admin.fn_day_status AS status_of_today FROM dual;
PROMPT -- On a weekday or holiday: ORA-20101 / ORA-20102 (DENIED). On a free weekend day the insert works and is rolled back. Either way it is in the audit log.
INSERT INTO umwariwase_admin.deceased_person (full_name, id_number, gender) VALUES ('Employee Test', '7777777777777702', 'MASCULINO');
ROLLBACK;
PROMPT -- expected ORA-01031: insufficient privileges (an employee cannot switch the rule off)
ALTER TRIGGER umwariwase_admin.trg_deceased_person_rules DISABLE;
PROMPT -- expected ORA-00942 (an employee cannot read or change the audit log)
SELECT COUNT(*) FROM umwariwase_admin.audit_log;
PROMPT -- expected ORA-00942 (an employee cannot change the holidays)
DELETE FROM umwariwase_admin.holidays;
PROMPT -- expected PLS-00201 (no right on the test-date package)
BEGIN umwariwase_admin.pkg_kintrace_rules.set_test_date(DATE '2026-12-13'); END;
/

PROMPT
PROMPT ===== C. THE AUDITOR (kt_auditor): reads the audit log, changes nothing =====
CONNECT kt_auditor/"&v_pw_aud"@//localhost:1521/&v_pdb
SHOW USER
COLUMN db_user FORMAT A14
COLUMN reason FORMAT A46
SELECT audit_id, db_user, TO_CHAR(action_time,'YYYY-MM-DD HH24:MI:SS') AS action_time, table_name, operation, result, reason
FROM   umwariwase_admin.audit_log WHERE db_user = 'KT_EMPLOYEE1' ORDER BY audit_id;
PROMPT -- expected ORA-01031: insufficient privileges (read only)
UPDATE umwariwase_admin.audit_log SET result = 'ALLOWED' WHERE result = 'DENIED';
PROMPT -- expected ORA-00942
INSERT INTO umwariwase_admin.deceased_person (full_name, id_number, gender) VALUES ('Auditor', '7777777777777704', 'MASCULINO');

PROMPT
PROMPT ===== D. Back as the owner: summary of everything the audit log recorded for these users =====
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
SELECT db_user, result, COUNT(*) AS attempts FROM audit_log GROUP BY db_user, result ORDER BY db_user, result;

SPOOL OFF
