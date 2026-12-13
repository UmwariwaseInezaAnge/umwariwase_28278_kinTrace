-- ============================================================================
-- 05_staging_load.sql - Task 7: staging table (all text columns) and load
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase IV)
-- Run with   : SQL*Plus from the repository root folder (spool files go to screenshots/)
-- ============================================================================

-- ---- Settings (same as Phase III) -------------------------------------------
DEFINE v_group = i
DEFINE v_sid   = 28278
DEFINE v_fname = umwariwase
DEFINE v_proj  = kintrace
DEFINE v_pdb   = '&v_group._&v_sid._&v_fname._&v_proj._db'
DEFINE v_user  = '&v_fname._admin'
DEFINE v_pwd   = '<your_password>'
-- -----------------------------------------------------------------------------
SET ECHO ON FEEDBACK ON VERIFY OFF LINESIZE 220 PAGESIZE 200 TRIMSPOOL ON SERVEROUTPUT ON SIZE UNLIMITED
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
SPOOL screenshots/04_05_staging_load_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 7. All staging columns are TEXT (VARCHAR2) so that no row can be rejected during the load.
-- src_row = row number of the Excel sheet (data starts at row 3). Column names are the English
-- names of the 30 source fields in the same order as the workbook.

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_deceased_raw PURGE';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE stg_deceased_raw (
  src_row                VARCHAR2(1000),
  found_state            VARCHAR2(1000),
  found_municipality     VARCHAR2(1000),
  found_address          VARCHAR2(1000),
  admission_day_month    VARCHAR2(1000),
  admission_year         VARCHAR2(1000),
  full_name_raw          VARCHAR2(1000),
  admission_name         VARCHAR2(1000),
  birth_state            VARCHAR2(1000),
  birth_municipality     VARCHAR2(1000),
  birth_day_month        VARCHAR2(1000),
  birth_year             VARCHAR2(1000),
  age                    VARCHAR2(1000),
  gender                 VARCHAR2(1000),
  curp                   VARCHAR2(1000),
  electoral_state        VARCHAR2(1000),
  electoral_municipality VARCHAR2(1000),
  complexion             VARCHAR2(1000),
  height                 VARCHAR2(1000),
  hair                   VARCHAR2(1000),
  skin                   VARCHAR2(1000),
  teeth                  VARCHAR2(1000),
  facial_hair            VARCHAR2(1000),
  eyes                   VARCHAR2(1000),
  particular_signs       VARCHAR2(1000),
  scars                  VARCHAR2(1000),
  tattoos                VARCHAR2(1000),
  clothing               VARCHAR2(1000),
  objects                VARCHAR2(1000),
  case_file              VARCHAR2(1000),
  capture_date           VARCHAR2(1000)
) TABLESPACE &v_proj._data;

PROMPT ============================================================================
PROMPT NOW LOAD THE CSV with SQL*Loader (run in a normal Windows/Linux command prompt,
PROMPT from the repository root, NOT inside SQL*Plus):
PROMPT
PROMPT   sqlldr userid=&v_user./&v_pwd.@//localhost:1521/&v_pdb control=database/dml/05_staging_load.ctl log=screenshots/04_05_sqlldr.log
PROMPT
PROMPT (Alternative: SQL Developer > right-click table STG_DECEASED_RAW > Import Data, choose
PROMPT  data/staging/deceased_persons_mexico_staging.csv, encoding UTF-8, header row = yes.)
PROMPT Then run the check below.
PROMPT ============================================================================

PROMPT == Check after the load: expected 1405 rows, src_row 3 to 1407 ==
SELECT COUNT(*) AS rows_loaded, MIN(TO_NUMBER(src_row)) AS first_row, MAX(TO_NUMBER(src_row)) AS last_row
FROM   stg_deceased_raw;

SELECT src_row, found_state, found_municipality, admission_year, age, gender, capture_date
FROM   stg_deceased_raw WHERE ROWNUM <= 5 ORDER BY TO_NUMBER(src_row);
SPOOL OFF
