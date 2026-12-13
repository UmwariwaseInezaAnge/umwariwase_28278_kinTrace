
-- ============================================================================
-- 04_archive_log.sql - Task 4: Archive Log Mode
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace
-- Course     : INSY 8311 - Database Development with PL/SQL
-- ============================================================================

-- PART A: Check the original logging mode
-- Run as SYSDBA in CDB$ROOT before enabling ARCHIVELOG.

SELECT name, log_mode
FROM v$database;

-- Original result: NOARCHIVELOG


-- PART B: Configure the archive destination
-- Run as SYSDBA in CDB$ROOT.

ALTER SYSTEM SET LOG_ARCHIVE_DEST_1 =
'LOCATION=C:\APP\SMILE\PRODUCT\21C\ORADATA\XE\ARCHIVELOG'
SCOPE=BOTH;

-- The following commands were executed in SQL*Plus:
-- SHUTDOWN IMMEDIATE
-- STARTUP MOUNT
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;

-- PART C: Verify the final logging mode
-- Run as SYSDBA in CDB$ROOT or the KinTrace PDB.

SELECT name, log_mode
FROM v$database;

-- Expected result:
-- XE | ARCHIVELOG

-- SQL*Plus verification:
-- ARCHIVE LOG LIST;

-- KinTrace PDB:
-- I_28278_KINTRACE_DB
-- Expected status: READ WRITE
