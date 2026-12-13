-- ============================================================================
-- 01_create_holidays_audit.sql - Task 1: HOLIDAYS and AUDIT_LOG tables
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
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
SPOOL screenshots/06_01_holidays_audit_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


-- Task 1. HOLIDAYS (public holidays) and AUDIT_LOG (every attempt to change protected data).
BEGIN EXECUTE IMMEDIATE 'DROP TABLE audit_log PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE holidays PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF; END;
/

CREATE TABLE holidays (
  holiday_id    NUMBER(6) GENERATED ALWAYS AS IDENTITY,
  holiday_date  DATE           CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name  VARCHAR2(100)  CONSTRAINT nn_holidays_holiday_name NOT NULL
) TABLESPACE &v_proj._data;
ALTER TABLE holidays ADD CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE holidays ADD CONSTRAINT uq_holidays_holiday_date UNIQUE (holiday_date) USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
-- A holiday is a whole day: the time part must be midnight so that the date comparison is exact.
ALTER TABLE holidays ADD CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date)) ENABLE VALIDATE;

CREATE TABLE audit_log (
  audit_id       NUMBER(12) GENERATED ALWAYS AS IDENTITY,
  db_user        VARCHAR2(128)  CONSTRAINT nn_audit_log_db_user NOT NULL,
  os_user        VARCHAR2(128),
  host           VARCHAR2(128),
  action_time    TIMESTAMP      DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_action_time NOT NULL,
  table_name     VARCHAR2(30)   CONSTRAINT nn_audit_log_table_name NOT NULL,
  operation      VARCHAR2(10)   CONSTRAINT nn_audit_log_operation NOT NULL,
  result         VARCHAR2(7)    CONSTRAINT nn_audit_log_result NOT NULL,
  reason         VARCHAR2(200)  CONSTRAINT nn_audit_log_reason NOT NULL,
  rows_affected  NUMBER(10),
  rule_date      DATE           CONSTRAINT nn_audit_log_rule_date NOT NULL
) TABLESPACE &v_proj._data;
ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id) USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_operation CHECK (operation IN ('INSERT','UPDATE','DELETE')) ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_result CHECK (result IN ('ALLOWED','DENIED')) ENABLE VALIDATE;
CREATE INDEX idx_audit_log_user_time ON audit_log (db_user, action_time) TABLESPACE &v_proj._idx;
CREATE INDEX idx_audit_log_result ON audit_log (result, action_time) TABLESPACE &v_proj._idx;

-- Public holidays of Rwanda (sample dataset typed in by the administrator; verify on www.gov.rw/holidays).
-- Holidays whose date changes every year (Easter, Eid) are not loaded: the administrator adds them when announced.
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-28', 'Boxing Day Holiday (compensation day)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-02', 'New Year Holiday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-01', 'Labour Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-04', 'Liberation Day');
COMMIT;

CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date, holiday_name, TO_CHAR(holiday_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name
FROM   holidays
WHERE  holiday_date BETWEEN TRUNC(SYSDATE) AND ADD_MONTHS(TRUNC(SYSDATE), 1)
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_audit_summary AS
SELECT db_user, table_name, operation, result, COUNT(*) AS attempts, MIN(action_time) AS first_attempt, MAX(action_time) AS last_attempt
FROM   audit_log
GROUP  BY db_user, table_name, operation, result
WITH READ ONLY;

PROMPT == Holidays loaded ==
SELECT holiday_id, holiday_date, TO_CHAR(holiday_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day, holiday_name FROM holidays ORDER BY holiday_date;
PROMPT == Constraints of the two new tables ==
SELECT table_name, constraint_name, constraint_type, status, validated FROM user_constraints WHERE table_name IN ('HOLIDAYS','AUDIT_LOG') ORDER BY table_name, constraint_type, constraint_name;

SPOOL OFF
