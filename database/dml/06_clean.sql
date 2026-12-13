-- ============================================================================
-- 06_clean.sql - Task 8: clean the staging data and log every step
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
SPOOL screenshots/04_06_clean_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 8. The raw staging table STG_DECEASED_RAW is never changed. Cleaning is done on a copy,
-- STG_DECEASED_CLEAN, and every step writes how many rows it changed into CLEANING_LOG.
-- This script only contains ASCII characters; the letter N-tilde is written with UNISTR.

BEGIN EXECUTE IMMEDIATE 'DROP TABLE stg_deceased_clean PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE cleaning_log PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF; END;
/

CREATE TABLE cleaning_log (
  step_no       NUMBER(3)      NOT NULL,
  step_name     VARCHAR2(200)  NOT NULL,
  rows_changed  NUMBER(10)     NOT NULL,
  logged_at     TIMESTAMP      DEFAULT SYSTIMESTAMP NOT NULL
) TABLESPACE &v_proj._data;

CREATE TABLE stg_deceased_clean TABLESPACE &v_proj._data AS SELECT * FROM stg_deceased_raw;

-- Typed columns that receive the converted values (text -> number / date).
ALTER TABLE stg_deceased_clean ADD (
  admission_year_n NUMBER(4),
  birth_year_n     NUMBER(4),
  age_min          NUMBER(3),
  age_max          NUMBER(3),
  height_m         NUMBER(3,2),
  capture_dt       DATE,
  seq              NUMBER(6)
);

DECLARE
  v_step  NUMBER := 0;
  v_set   VARCHAR2(8000);
  v_where VARCHAR2(8000);
  v_n     NUMBER;
  v_cm    NUMBER;

  PROCEDURE log_step (p_name IN VARCHAR2, p_rows IN NUMBER) IS
  BEGIN
    v_step := v_step + 1;
    INSERT INTO cleaning_log (step_no, step_name, rows_changed) VALUES (v_step, p_name, p_rows);
    DBMS_OUTPUT.PUT_LINE(LPAD(v_step, 2) || '  ' || RPAD(p_name, 78) || LPAD(p_rows, 6));
  END log_step;

  -- Builds "col=f(col),..." and "col=x OR ..." lists over the text columns that are not in p_skip.
  PROCEDURE run_on_columns (p_name IN VARCHAR2, p_set_tpl IN VARCHAR2, p_where_tpl IN VARCHAR2, p_skip IN VARCHAR2) IS
  BEGIN
    v_set := NULL; v_where := NULL;
    FOR r IN (SELECT column_name FROM user_tab_columns
              WHERE  table_name = 'STG_DECEASED_CLEAN' AND data_type = 'VARCHAR2' AND column_name <> 'SRC_ROW'
              AND    INSTR(',' || p_skip || ',', ',' || column_name || ',') = 0
              ORDER  BY column_id) LOOP
      v_set   := v_set   || CASE WHEN v_set   IS NULL THEN '' ELSE ', '   END || REPLACE(p_set_tpl,   '#', r.column_name);
      v_where := v_where || CASE WHEN v_where IS NULL THEN '' ELSE ' OR ' END || REPLACE(p_where_tpl, '#', r.column_name);
    END LOOP;
    EXECUTE IMMEDIATE 'UPDATE stg_deceased_clean SET ' || v_set || ' WHERE ' || v_where;
    log_step(p_name, SQL%ROWCOUNT);
  END run_on_columns;
BEGIN
  SELECT COUNT(*) INTO v_n FROM stg_deceased_clean;
  log_step('Copied raw staging rows into STG_DECEASED_CLEAN (rows copied)', v_n);

  -- 0. Safety: remove carriage-return characters that a Windows/Linux line-ending mix can leave in the last column
  run_on_columns('Removed hidden carriage-return characters (rows changed)', '# = REPLACE(#, CHR(13))', '# LIKE ''%'' || CHR(13) || ''%''', '');

  -- 1. Trim spaces
  run_on_columns('Trim leading/trailing spaces (rows changed)', '# = TRIM(#)', '# <> TRIM(#)', '');

  -- 2. Markers: S/D = no data -> NULL (all columns); ANONIMIZADO -> NULL except the columns where it means "recorded"
  run_on_columns('S/D (no data) set to NULL (rows changed)', '# = NULLIF(#, ''S/D'')', '# = ''S/D''', '');
  run_on_columns('ANONIMIZADO set to NULL in personal columns (rows changed)', '# = NULLIF(#, ''ANONIMIZADO'')', '# = ''ANONIMIZADO''',
                 'ADMISSION_NAME,PARTICULAR_SIGNS,SCARS,TATTOOS,CLOTHING,OBJECTS');

  -- 3. Convert types
  UPDATE stg_deceased_clean SET admission_year_n = TO_NUMBER(admission_year) WHERE REGEXP_LIKE(admission_year, '^[0-9]{4}$');
  log_step('Converted admission year text to number (rows converted)'  , SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET birth_year_n = TO_NUMBER(birth_year) WHERE REGEXP_LIKE(birth_year, '^[0-9]{4}$');
  log_step('Converted birth year text to number (rows converted)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean
  SET    age_min = CASE WHEN REGEXP_LIKE(age, '^[0-9]+$') THEN TO_NUMBER(age) ELSE TO_NUMBER(REGEXP_SUBSTR(age, '[0-9]+', 1, 1)) END,
         age_max = CASE WHEN REGEXP_LIKE(age, '^[0-9]+$') THEN TO_NUMBER(age) ELSE TO_NUMBER(REGEXP_SUBSTR(age, '[0-9]+', 1, 2)) END
  WHERE  REGEXP_LIKE(age, '^[0-9]+(-[0-9]+)?$');
  log_step('Converted age text to age_min / age_max, ranges like 60-65 split (rows converted)', SQL%ROWCOUNT);
  SELECT COUNT(*) INTO v_cm FROM stg_deceased_clean WHERE REGEXP_LIKE(height, '^[0-9]{3}$');
  -- A height of 3 digits (165) is in centimetres: divide by 100 while converting, so it fits NUMBER(3,2).
  UPDATE stg_deceased_clean
  SET    height_m = CASE WHEN TO_NUMBER(height, '999999D99', 'NLS_NUMERIC_CHARACTERS=''.,''') >= 100
                         THEN TO_NUMBER(height, '999999D99', 'NLS_NUMERIC_CHARACTERS=''.,''') / 100
                         ELSE TO_NUMBER(height, '999999D99', 'NLS_NUMERIC_CHARACTERS=''.,''') END
  WHERE  REGEXP_LIKE(height, '^[0-9]+(\.[0-9]+)?$');
  log_step('Converted height text to number (rows converted)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET capture_dt = TO_DATE(capture_date, 'DD/MM/YYYY')
  WHERE  REGEXP_LIKE(capture_date, '^[0-9]{2}/[0-9]{2}/[0-9]{4}$');
  log_step('Converted capture date text DD/MM/YYYY to DATE (rows converted)', SQL%ROWCOUNT);

  -- 4. Fix impossible values found in Phase II
  UPDATE stg_deceased_clean SET admission_year_n = NULL WHERE admission_year_n NOT BETWEEN 2005 AND 2026;
  log_step('Impossible admission years (2027, 2028, 3027) set to NULL (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET birth_year_n = NULL WHERE birth_year_n NOT BETWEEN 1900 AND 2026;
  log_step('Impossible birth years set to NULL (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET capture_dt = ADD_MONTHS(capture_dt, 120) WHERE capture_dt < DATE '2026-01-01';
  log_step('Capture date typo 2016 corrected to 2026 (rows changed)', SQL%ROWCOUNT);
  log_step('Height written in centimetres (165) converted to metres (rows changed, done during the conversion above)', v_cm);

  -- 5. Merge spelling variants
  UPDATE stg_deceased_clean SET skin = CASE skin
      WHEN 'BLANCA' THEN 'BLANCO' WHEN 'MORENA CLARA' THEN 'MORENO CLARO' WHEN 'MORENO CLARA' THEN 'MORENO CLARO'
      WHEN 'TRIGUENO' THEN UNISTR('TRIGUE\00D1O') WHEN 'NO DETERMINABLE' THEN 'INDETERMINABLE' END
  WHERE  skin IN ('BLANCA','MORENA CLARA','MORENO CLARA','TRIGUENO','NO DETERMINABLE');
  log_step('Merged spelling variants in skin (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET eyes = CASE eyes
      WHEN 'CAFE OBSCURO' THEN 'CAFE OSCURO' WHEN 'CAFES' THEN 'CAFE' WHEN 'VERDES' THEN 'VERDE' WHEN 'NO DETERMINABLE' THEN 'INDETERMINABLE' END
  WHERE  eyes IN ('CAFE OBSCURO','CAFES','VERDES','NO DETERMINABLE');
  log_step('Merged spelling variants in eyes (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET complexion = CASE complexion
      WHEN 'NO DETERMINABLE' THEN 'INDETERMINABLE'
      WHEN 'DELGADA' THEN 'ECTOMORFO' WHEN 'ECTOMORFO (DELGADO)' THEN 'ECTOMORFO'
      WHEN 'MEDIANA' THEN 'MESOMORFO' WHEN 'MESOMORFO (MEDIANO Y ROBUSTO)' THEN 'MESOMORFO'
      WHEN 'OBESA' THEN 'ENDOMORFO' WHEN 'ENDOMORFO (OBESO)' THEN 'ENDOMORFO' END
  WHERE  complexion IN ('NO DETERMINABLE','DELGADA','ECTOMORFO (DELGADO)','MEDIANA','MESOMORFO (MEDIANO Y ROBUSTO)','OBESA','ENDOMORFO (OBESO)');
  log_step('Merged spelling variants in complexion (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean
  SET    found_municipality = REPLACE(REGEXP_REPLACE(found_municipality, '^ALCALDIA ', ''), 'CUAHUTEMOC', 'CUAUHTEMOC')
  WHERE  found_municipality LIKE 'ALCALDIA %' OR found_municipality LIKE '%CUAHUTEMOC%';
  log_step('Standardised place names (ALCALDIA prefix, CUAHUTEMOC) (rows changed)', SQL%ROWCOUNT);

  -- 6. Text found in the wrong column (shifted values): set the affected cell to NULL
  UPDATE stg_deceased_clean SET facial_hair = NULL
  WHERE  facial_hair LIKE '%PANTALON%' OR facial_hair LIKE '%PLAYERA%' OR facial_hair LIKE '%SABANA%' OR facial_hair LIKE '%OSCURO, ONDULADO%';
  log_step('Clothing/hair text found in facial_hair set to NULL (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET skin = NULL WHERE skin = 'CORTO';
  log_step('Hair length found in skin set to NULL (rows changed)', SQL%ROWCOUNT);
  UPDATE stg_deceased_clean SET eyes = NULL WHERE eyes LIKE '%RAPADO%';
  log_step('Hair text found in eyes set to NULL (rows changed)', SQL%ROWCOUNT);

  -- 7. Remove exact duplicates (all 30 cleaned text columns equal); the first source row is kept
  v_set := NULL;
  FOR r IN (SELECT column_name FROM user_tab_columns
            WHERE table_name = 'STG_DECEASED_CLEAN' AND data_type = 'VARCHAR2' AND column_name <> 'SRC_ROW' ORDER BY column_id) LOOP
    v_set := v_set || CASE WHEN v_set IS NULL THEN '' ELSE ', ' END || r.column_name;
  END LOOP;
  EXECUTE IMMEDIATE 'DELETE FROM stg_deceased_clean WHERE ROWID IN (SELECT rid FROM (SELECT ROWID AS rid, ROW_NUMBER() OVER (PARTITION BY '
                    || v_set || ' ORDER BY TO_NUMBER(src_row)) AS rn FROM stg_deceased_clean) WHERE rn > 1)';
  log_step('Exact duplicate rows removed (rows deleted)', SQL%ROWCOUNT);

  -- 8. Final sequence number 1..n in source order (used to link the demo data and the child tables)
  UPDATE stg_deceased_clean c
  SET    seq = (SELECT x.rn FROM (SELECT src_row AS sr, ROW_NUMBER() OVER (ORDER BY TO_NUMBER(src_row)) AS rn FROM stg_deceased_clean) x
                WHERE  x.sr = c.src_row);
  log_step('Sequence number assigned to the remaining rows (rows changed)', SQL%ROWCOUNT);

  SELECT COUNT(*) INTO v_n FROM stg_deceased_clean;
  log_step('Rows left in STG_DECEASED_CLEAN (final row count)', v_n);
  COMMIT;
END;
/

PROMPT == Cleaning log: rows changed by each step ==
COLUMN step_name FORMAT A85
SELECT step_no, step_name, rows_changed FROM cleaning_log ORDER BY step_no;

PROMPT == Check: raw table untouched (expected 1405) and clean table ==
SELECT (SELECT COUNT(*) FROM stg_deceased_raw)   AS raw_rows,
       (SELECT COUNT(*) FROM stg_deceased_clean) AS clean_rows
FROM dual;
SPOOL OFF
