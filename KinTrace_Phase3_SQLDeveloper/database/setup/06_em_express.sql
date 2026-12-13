
-- ============================================================================
-- 06_em_express.sql - Task 6: EM Express HTTPS Port for KinTrace PDB
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace
-- Course     : INSY 8311 - Database Development with PL/SQL
-- PDB        : I_28278_KINTRACE_DB
-- Admin user : UMWARIWASE_ADMIN
-- HTTPS Port : 5578
-- ============================================================================

SET DEFINE OFF
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200

-- Step 1: Move into the KinTrace PDB
ALTER SESSION SET CONTAINER = I_28278_KINTRACE_DB;

-- Confirm the current container
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS container
FROM dual;

-- Step 2: Configure the EM Express HTTPS port
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5578);

-- Step 3: Verify the configured HTTPS port
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT() AS https_port
FROM dual;

-- Step 4: Check the dispatcher configuration
SELECT value
FROM v$parameter
WHERE name = 'dispatchers';
