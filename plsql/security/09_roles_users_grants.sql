-- ============================================================================
-- 09_roles_users_grants.sql - Task 6: roles, users and least-privilege grants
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
SPOOL screenshots/06_09_roles_users_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


-- Task 6. Least privilege: nobody gets more than the job needs.
--   kt_visitor_role : the public web page. Can ONLY run sp_verify_visitor. No table is visible.
--   kt_admin_role   : employees. Change the data tables (the weekday/holiday trigger still applies) and run the
--                     registration procedures. Cannot read the audit log, change holidays, disable triggers.
--   kt_auditor_role : read the audit log and holidays, nothing else.
-- The procedures run with their OWNER's rights (the default, AUTHID DEFINER), so a visitor can use
-- sp_verify_visitor without any right on the tables underneath.
DEFINE v_pw_web = '<your_web_password>'
DEFINE v_pw_emp = '<your_emp_password>'
DEFINE v_pw_aud = '<your_aud_password>'

BEGIN
  FOR r IN (SELECT username FROM dba_users WHERE username IN ('KT_WEB_USER','KT_EMPLOYEE1','KT_AUDITOR')) LOOP
    EXECUTE IMMEDIATE 'DROP USER ' || r.username || ' CASCADE';
  END LOOP;
  FOR r IN (SELECT role FROM dba_roles WHERE role IN ('KT_VISITOR_ROLE','KT_ADMIN_ROLE','KT_AUDITOR_ROLE')) LOOP
    EXECUTE IMMEDIATE 'DROP ROLE ' || r.role;
  END LOOP;
END;
/

CREATE ROLE kt_visitor_role;
CREATE ROLE kt_admin_role;
CREATE ROLE kt_auditor_role;

-- Visitor: one procedure only.
GRANT EXECUTE ON sp_verify_visitor TO kt_visitor_role;

-- Employee (administrator of the records).
GRANT SELECT, INSERT, UPDATE, DELETE ON deceased_person    TO kt_admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON forensic_case      TO kt_admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON relative           TO kt_admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON deceased_relative  TO kt_admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON identifying_mark   TO kt_admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON belonging          TO kt_admin_role;
GRANT SELECT ON state       TO kt_admin_role;
GRANT SELECT ON location    TO kt_admin_role;
GRANT SELECT ON facility    TO kt_admin_role;
GRANT SELECT ON notification TO kt_admin_role;
GRANT SELECT ON vw_case_report TO kt_admin_role;
GRANT EXECUTE ON sp_register_deceased TO kt_admin_role;
GRANT EXECUTE ON sp_add_relative      TO kt_admin_role;
GRANT EXECUTE ON sp_mark_claimed      TO kt_admin_role;
GRANT EXECUTE ON sp_verify_visitor    TO kt_admin_role;
GRANT EXECUTE ON fn_day_status        TO kt_admin_role;

-- Auditor.
GRANT SELECT ON audit_log        TO kt_auditor_role;
GRANT SELECT ON vw_audit_summary TO kt_auditor_role;
GRANT SELECT ON holidays         TO kt_auditor_role;
GRANT EXECUTE ON sp_search_audit TO kt_auditor_role;

-- NOT granted to anybody: pkg_kintrace_rules (test date), sp_audit_log, sp_enforce_rule, ALTER TRIGGER, any DML on
-- audit_log or holidays. Only the owner (DBA) can maintain those.

CREATE USER kt_web_user  IDENTIFIED BY "&v_pw_web";
CREATE USER kt_employee1 IDENTIFIED BY "&v_pw_emp";
CREATE USER kt_auditor   IDENTIFIED BY "&v_pw_aud";
GRANT CREATE SESSION TO kt_web_user;
GRANT CREATE SESSION TO kt_employee1;
GRANT CREATE SESSION TO kt_auditor;
GRANT kt_visitor_role TO kt_web_user;
GRANT kt_admin_role   TO kt_employee1;
GRANT kt_auditor_role TO kt_auditor;

PROMPT == Who has which role ==
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('KT_WEB_USER','KT_EMPLOYEE1','KT_AUDITOR') ORDER BY grantee;
PROMPT == Privileges of each role (object privileges on the project objects) ==
COLUMN grantee FORMAT A18
COLUMN table_name FORMAT A22
COLUMN privilege FORMAT A10
SELECT grantee, table_name, LISTAGG(privilege, ', ') WITHIN GROUP (ORDER BY privilege) AS privileges
FROM   user_tab_privs_made WHERE grantee LIKE 'KT\_%' ESCAPE '\' GROUP BY grantee, table_name ORDER BY grantee, table_name;

SPOOL OFF
