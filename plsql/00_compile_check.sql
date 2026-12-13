-- ============================================================================
-- 00_compile_check.sql - proof that every PL/SQL object compiled without errors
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
SPOOL screenshots/05_00_compile_check_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT == Status of every PL/SQL object (all must be VALID) ==
COLUMN object_name FORMAT A30
SELECT object_name, object_type, status, TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI:SS') AS compiled_at
FROM   user_objects
WHERE  object_type IN ('PACKAGE','PACKAGE BODY','PROCEDURE','FUNCTION') AND object_name NOT LIKE 'SP_TEST%'
ORDER  BY object_type, object_name;

PROMPT == Compilation errors (expected: no rows selected) ==
SELECT name, type, line, position, text FROM user_errors ORDER BY name, type, sequence;

SPOOL OFF
