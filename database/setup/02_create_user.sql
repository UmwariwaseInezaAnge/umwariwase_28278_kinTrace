
-- ============================================================================
-- 02_create_user.sql - Task 2: Create the PDB administrator user
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase III)
-- Tool       : Oracle SQL Developer, Run Script (F5)
-- PDB        : i_28278_kintrace_db
-- Admin user : umwariwase_admin
-- ============================================================================

SET DEFINE OFF
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

-- Connect using SYS as SYSDBA to the XE service.
-- Current container before execution: CDB$ROOT.

SPOOL 02_create_user_output.txt

PROMPT ============================================================
PROMPT KINTRACE - TASK 2: CREATE PDB ADMINISTRATOR
PROMPT ============================================================

PROMPT == Verify current user and container ==

SHOW USER
SHOW CON_NAME

PROMPT == Switch into the KinTrace PDB ==

ALTER SESSION SET CONTAINER = i_28278_kintrace_db;

PROMPT == Verify the active PDB ==

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS container,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT == Create the KinTrace administrator ==

CREATE USER umwariwase_admin
IDENTIFIED BY <your_password>;

PROMPT == Grant DBA privileges ==

GRANT DBA TO umwariwase_admin;

PROMPT == Verify user creation ==

SELECT username,
       account_status,
       created
FROM dba_users
WHERE username = 'UMWARIWASE_ADMIN';

PROMPT == Verify granted roles ==

SELECT grantee,
       granted_role
FROM dba_role_privs
WHERE grantee = 'UMWARIWASE_ADMIN';

PROMPT ============================================================
PROMPT TASK 2 USER CREATION COMPLETED
PROMPT ============================================================

SPOOL OFF
