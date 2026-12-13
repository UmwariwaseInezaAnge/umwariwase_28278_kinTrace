
-- ============================================================================
-- 03_tablespaces.sql - Task 3: Create data, index and temporary tablespaces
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

-- Connect using SYSDBA_XE (SYS with SYSDBA role).
-- Current container before execution: CDB$ROOT.

SPOOL 03_tablespaces_output.txt

PROMPT ============================================================
PROMPT KINTRACE - TASK 3: TABLESPACE CREATION
PROMPT ============================================================

PROMPT == Verify current user ==

SHOW USER

PROMPT == Switch into the KinTrace PDB ==

ALTER SESSION SET CONTAINER = i_28278_kintrace_db;

PROMPT == Verify active container ==

SHOW CON_NAME

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS container
FROM dual;

PROMPT == Locate the SYSTEM datafile directory ==

DECLARE
    v_dir VARCHAR2(500);
    v_count NUMBER;
BEGIN
    -- Check whether the three tablespaces already exist.
    SELECT COUNT(*)
    INTO v_count
    FROM dba_tablespaces
    WHERE tablespace_name IN
          ('KINTRACE_DATA', 'KINTRACE_IDX', 'KINTRACE_TEMP');

    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'One or more KinTrace tablespaces already exist. Check before rerunning.'
        );
    END IF;

    -- Find the directory containing the PDB SYSTEM datafile.
    SELECT SUBSTR(
               MIN(file_name),
               1,
               INSTR(MIN(file_name), '\', -1)
           )
    INTO v_dir
    FROM dba_data_files
    WHERE tablespace_name = 'SYSTEM';

    IF v_dir IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Could not locate the SYSTEM datafile directory.'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Datafile directory: ' || v_dir);

    -- Create the data tablespace.
    EXECUTE IMMEDIATE
        'CREATE TABLESPACE kintrace_data ' ||
        'DATAFILE ''' || v_dir || 'kintrace_data01.dbf'' ' ||
        'SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G';

    DBMS_OUTPUT.PUT_LINE('KINTRACE_DATA created successfully.');

    -- Create the index tablespace.
    EXECUTE IMMEDIATE
        'CREATE TABLESPACE kintrace_idx ' ||
        'DATAFILE ''' || v_dir || 'kintrace_idx01.dbf'' ' ||
        'SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';

    DBMS_OUTPUT.PUT_LINE('KINTRACE_IDX created successfully.');

    -- Create the temporary tablespace.
    EXECUTE IMMEDIATE
        'CREATE TEMPORARY TABLESPACE kintrace_temp ' ||
        'TEMPFILE ''' || v_dir || 'kintrace_temp01.dbf'' ' ||
        'SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M';

    DBMS_OUTPUT.PUT_LINE('KINTRACE_TEMP created successfully.');

END;
/

PROMPT == Assign default and temporary tablespaces to the admin user ==

ALTER USER umwariwase_admin
    DEFAULT TABLESPACE kintrace_data
    TEMPORARY TABLESPACE kintrace_temp
    QUOTA UNLIMITED ON kintrace_data
    QUOTA UNLIMITED ON kintrace_idx;

PROMPT == Verify tablespace creation ==

SELECT tablespace_name,
       contents,
       status
FROM dba_tablespaces
WHERE tablespace_name IN
      ('KINTRACE_DATA', 'KINTRACE_IDX', 'KINTRACE_TEMP')
ORDER BY tablespace_name;

PROMPT == Verify datafiles and tempfiles ==

SELECT tablespace_name,
       file_name,
       bytes / 1024 / 1024 AS size_mb
FROM dba_data_files
WHERE tablespace_name IN ('KINTRACE_DATA', 'KINTRACE_IDX');

SELECT tablespace_name,
       file_name,
       bytes / 1024 / 1024 AS size_mb
FROM dba_temp_files
WHERE tablespace_name = 'KINTRACE_TEMP';

PROMPT == Verify administrator tablespace settings ==

SELECT username,
       default_tablespace,
       temporary_tablespace,
       account_status
FROM dba_users
WHERE username = 'UMWARIWASE_ADMIN';

PROMPT == Verify administrator quotas ==

SELECT username,
       tablespace_name,
       max_bytes
FROM dba_ts_quotas
WHERE username = 'UMWARIWASE_ADMIN';

PROMPT ============================================================
PROMPT TASK 3 EXECUTION FINISHED
PROMPT ============================================================

SPOOL OFF
