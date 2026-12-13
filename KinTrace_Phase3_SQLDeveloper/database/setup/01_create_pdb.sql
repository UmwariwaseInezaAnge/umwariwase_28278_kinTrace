
-- ============================================================================
-- 01_create_pdb.sql - Task 1: Create, open and save the state of the PDB
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase III)
-- Run with   : SQL Developer, connected as SYS AS SYSDBA to XE
-- ============================================================================

-- 1. Project configuration
DEFINE v_group = i
DEFINE v_sid   = 28278
DEFINE v_fname = umwariwase
DEFINE v_proj  = kintrace
DEFINE v_pdb   = i_28278_kintrace_db

-- 2. SQL*Plus settings
SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100
SET TRIMSPOOL ON
SET SERVEROUTPUT ON

-- IMPORTANT:
-- Connect using SYSDBA_XE (SYS with SYSDBA role).
-- Service name: XE
-- Current container must be CDB$ROOT.
-- Run this script using F5 (Run Script).

-- 3. Save execution output
SPOOL 01_create_pdb_output.txt

PROMPT ============================================================
PROMPT KINTRACE - TASK 1: CREATE THE PLUGGABLE DATABASE
PROMPT ============================================================

PROMPT == Execution date, time and session information ==

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME') AS container,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT == Verify current container ==

SHOW CON_NAME

PROMPT == Validate PDB name ==

DECLARE
    v VARCHAR2(200) := '&v_pdb';
BEGIN
    IF LENGTH(v) > 30 OR
       NOT REGEXP_LIKE(v, '^[a-z][a-z0-9_]*$') THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Invalid PDB name: ' || v
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'PDB name is valid: ' || v ||
        ' (' || LENGTH(v) || ' characters)'
    );
END;
/

PROMPT == Check whether the PDB already exists ==

SELECT name, open_mode
FROM v$pdbs
WHERE name = UPPER('&v_pdb');

PROMPT == Check whether the destination directory is available ==

-- Seed directory from your Oracle 21c XE installation
DEFINE v_seed_dir = C:\APP\SMILE\PRODUCT\21C\ORADATA\XE\PDBSEED\

-- New KinTrace PDB directory
DEFINE v_new_dir = C:\APP\SMILE\PRODUCT\21C\ORADATA\XE\I_28278_KINTRACE_DB\

PROMPT Seed directory: &v_seed_dir
PROMPT New PDB directory: &v_new_dir

PROMPT == Create the KinTrace PDB ==

CREATE PLUGGABLE DATABASE &v_pdb
    ADMIN USER pdb_boot IDENTIFIED BY Boot_28278
    FILE_NAME_CONVERT = ('&v_seed_dir', '&v_new_dir');

PROMPT == Open the KinTrace PDB ==

ALTER PLUGGABLE DATABASE &v_pdb OPEN;

PROMPT == Save the PDB state for automatic opening after restart ==

ALTER PLUGGABLE DATABASE &v_pdb SAVE STATE;

PROMPT == Verify PDB creation and open mode ==

SELECT con_id,
       name,
       open_mode,
       restricted
FROM v$pdbs
WHERE name = UPPER('&v_pdb');

PROMPT == Verify saved PDB state ==

SELECT con_name,
       state
FROM dba_pdb_saved_states
WHERE con_name = UPPER('&v_pdb');



SPOOL OFF
