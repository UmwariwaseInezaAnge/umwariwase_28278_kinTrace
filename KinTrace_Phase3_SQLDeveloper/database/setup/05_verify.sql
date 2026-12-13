
-- ============================================================================
-- 05_verify.sql - Task 5: Database Configuration Verification
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace
-- Course     : INSY 8311 - Database Development with PL/SQL
-- Tool       : Oracle SQL Developer, Run Script (F5)
-- PDB        : I_28278_KINTRACE_DB
-- Admin user : UMWARIWASE_ADMIN
-- ============================================================================

SET DEFINE OFF
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100

-- PART A: Confirm the current connection

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME') AS container
FROM dual;

-- PART B: Verify PDB existence and open status

SELECT con_id, name, open_mode, restricted
FROM v$pdbs
WHERE name = 'I_28278_KINTRACE_DB';

-- Verify that the PDB open state is saved

SELECT con_name, state
FROM dba_pdb_saved_states
WHERE con_name = 'I_28278_KINTRACE_DB';

-- PART C: Verify ARCHIVELOG mode

SELECT name, log_mode
FROM v$database;

-- PART D: Move into the KinTrace PDB

ALTER SESSION SET CONTAINER = I_28278_KINTRACE_DB;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS container
FROM dual;

-- PART E: Verify admin user's tablespace settings

SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'UMWARIWASE_ADMIN';

-- Verify admin user's tablespace quotas

SELECT tablespace_name,
       CASE
           WHEN max_bytes = -1 THEN 'UNLIMITED'
           ELSE TO_CHAR(max_bytes)
       END AS quota
FROM dba_ts_quotas
WHERE username = 'UMWARIWASE_ADMIN';

-- PART F: Verify tablespace sizes and autoextend settings

SELECT 'DATA/INDEX' AS type,
       tablespace_name,
       bytes/1024/1024 AS size_mb,
       autoextensible,
       increment_by *
       (SELECT TO_NUMBER(value)
        FROM v$parameter
        WHERE name = 'db_block_size') / 1024 / 1024 AS next_mb,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name IN ('KINTRACE_DATA', 'KINTRACE_IDX')

UNION ALL

SELECT 'TEMP',
       tablespace_name,
       bytes/1024/1024,
       autoextensible,
       increment_by *
       (SELECT TO_NUMBER(value)
        FROM v$parameter
        WHERE name = 'db_block_size') / 1024 / 1024,
       maxbytes/1024/1024
FROM dba_temp_files
WHERE tablespace_name = 'KINTRACE_TEMP'

ORDER BY 2;
