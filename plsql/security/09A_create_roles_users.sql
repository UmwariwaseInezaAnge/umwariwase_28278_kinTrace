
-- ============================================================================
-- 09A_create_roles_users.sql - Phase VI Task 9A: Create roles and users
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
-- Run using SYSDBA_XE in I_28278_KINTRACE_DB
-- ============================================================================

SET SERVEROUTPUT ON
SET FEEDBACK ON
SET VERIFY OFF

PROMPT
PROMPT == VERIFYING ADMINISTRATIVE CONNECTION ==

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT
PROMPT == CREATING ROLES ==

CREATE ROLE kt_visitor_role;
CREATE ROLE kt_admin_role;
CREATE ROLE kt_auditor_role;

PROMPT
PROMPT == CREATING USERS ==


CREATE USER kt_web_user
IDENTIFIED BY "<your_web_password>";

CREATE USER kt_employee1
IDENTIFIED BY "<your_emp_password>";

CREATE USER kt_auditor
IDENTIFIED BY "<your_aud_password>";

PROMPT
PROMPT == GRANTING LOGIN PRIVILEGES ==

GRANT CREATE SESSION TO kt_web_user;
GRANT CREATE SESSION TO kt_employee1;
GRANT CREATE SESSION TO kt_auditor;

PROMPT
PROMPT == ASSIGNING ROLES TO USERS ==

GRANT kt_visitor_role TO kt_web_user;
GRANT kt_admin_role TO kt_employee1;
GRANT kt_auditor_role TO kt_auditor;

PROMPT
PROMPT == VERIFYING CREATED USERS ==

SELECT username, account_status
FROM dba_users
WHERE username IN (
    'KT_WEB_USER',
    'KT_EMPLOYEE1',
    'KT_AUDITOR'
)
ORDER BY username;

PROMPT
PROMPT == VERIFYING CREATED ROLES ==

SELECT role
FROM dba_roles
WHERE role IN (
    'KT_VISITOR_ROLE',
    'KT_ADMIN_ROLE',
    'KT_AUDITOR_ROLE'
)
ORDER BY role;

PROMPT
PROMPT == VERIFYING ROLE ASSIGNMENTS ==

SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee IN (
    'KT_WEB_USER',
    'KT_EMPLOYEE1',
    'KT_AUDITOR'
)
ORDER BY grantee;

PROMPT
PROMPT ============================================================
PROMPT TASK 9A FINISHED
PROMPT ============================================================
