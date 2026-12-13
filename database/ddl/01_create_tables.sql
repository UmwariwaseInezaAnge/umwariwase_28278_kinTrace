-- ============================================================================
-- 01_create_tables.sql - Task 3: create the tables (parents before children)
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
SPOOL screenshots/04_01_create_tables_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Tables are created parent first, then child. All go to the data tablespace of Phase III.
-- NOT NULL constraints are named nn_<table>_<column>. Other constraints are added in 02_constraints.sql.

PROMPT == STATE ==
CREATE TABLE state (
  state_id             NUMBER(5) GENERATED ALWAYS AS IDENTITY,
  state_name           VARCHAR2(50) CONSTRAINT nn_state_state_name NOT NULL
) TABLESPACE &v_proj._data;

PROMPT == LOCATION ==
CREATE TABLE location (
  location_id          NUMBER(6) GENERATED ALWAYS AS IDENTITY,
  state_id             NUMBER(5) CONSTRAINT nn_location_state_id NOT NULL,
  municipality_or_zone VARCHAR2(60)
) TABLESPACE &v_proj._data;

PROMPT == FACILITY ==
CREATE TABLE facility (
  facility_id          NUMBER(4) GENERATED ALWAYS AS IDENTITY,
  facility_name        VARCHAR2(100) CONSTRAINT nn_facility_facility_name NOT NULL,
  facility_type        VARCHAR2(10) CONSTRAINT nn_facility_facility_type NOT NULL,
  city                 VARCHAR2(50) CONSTRAINT nn_facility_city NOT NULL
) TABLESPACE &v_proj._data;

PROMPT == DECEASED_PERSON ==
CREATE TABLE deceased_person (
  person_id            NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  full_name            VARCHAR2(120) CONSTRAINT nn_deceased_person_full_name NOT NULL,
  id_number            VARCHAR2(16) CONSTRAINT nn_deceased_person_id_number NOT NULL,
  gender               VARCHAR2(30) CONSTRAINT nn_deceased_person_gender NOT NULL,
  birth_year           NUMBER(4),
  age_min              NUMBER(3),
  age_max              NUMBER(3),
  birth_state_id       NUMBER(5),
  electoral_state_id   NUMBER(5),
  complexion           VARCHAR2(40),
  height_m             NUMBER(3,2),
  hair                 VARCHAR2(100),
  skin                 VARCHAR2(50),
  teeth                VARCHAR2(500),
  facial_hair          VARCHAR2(150),
  eyes                 VARCHAR2(80)
) TABLESPACE &v_proj._data;

PROMPT == FORENSIC_CASE ==
CREATE TABLE forensic_case (
  case_id              NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  person_id            NUMBER(10) CONSTRAINT nn_forensic_case_person_id NOT NULL,
  location_id          NUMBER(6) CONSTRAINT nn_forensic_case_location_id NOT NULL,
  facility_id          NUMBER(4) CONSTRAINT nn_forensic_case_facility_id NOT NULL,
  admission_year       NUMBER(4),
  admission_identity   VARCHAR2(30),
  record_capture_date  DATE CONSTRAINT nn_forensic_case_record_capture_date NOT NULL,
  registered_at        TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_forensic_case_registered_at NOT NULL,
  claim_status         VARCHAR2(10) DEFAULT 'UNCLAIMED' CONSTRAINT nn_forensic_case_claim_status NOT NULL,
  claimed_at           TIMESTAMP
) TABLESPACE &v_proj._data;

PROMPT == IDENTIFYING_MARK ==
CREATE TABLE identifying_mark (
  mark_id              NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  person_id            NUMBER(10) CONSTRAINT nn_identifying_mark_person_id NOT NULL,
  mark_type            VARCHAR2(10) CONSTRAINT nn_identifying_mark_mark_type NOT NULL,
  description          VARCHAR2(500)
) TABLESPACE &v_proj._data;

PROMPT == BELONGING ==
CREATE TABLE belonging (
  belonging_id         NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  case_id              NUMBER(10) CONSTRAINT nn_belonging_case_id NOT NULL,
  belonging_type       VARCHAR2(25) CONSTRAINT nn_belonging_belonging_type NOT NULL,
  description          VARCHAR2(500)
) TABLESPACE &v_proj._data;

PROMPT == RELATIVE ==
CREATE TABLE relative (
  relative_id          NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  full_name            VARCHAR2(120) CONSTRAINT nn_relative_full_name NOT NULL,
  id_number            VARCHAR2(16) CONSTRAINT nn_relative_id_number NOT NULL,
  phone                VARCHAR2(20) CONSTRAINT nn_relative_phone NOT NULL,
  email                VARCHAR2(120)
) TABLESPACE &v_proj._data;

PROMPT == DECEASED_RELATIVE ==
CREATE TABLE deceased_relative (
  person_id            NUMBER(10) CONSTRAINT nn_deceased_relative_person_id NOT NULL,
  relative_id          NUMBER(10) CONSTRAINT nn_deceased_relative_relative_id NOT NULL,
  relationship         VARCHAR2(10) CONSTRAINT nn_deceased_relative_relationship NOT NULL
) TABLESPACE &v_proj._data;

PROMPT == NOTIFICATION ==
CREATE TABLE notification (
  notification_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY,
  case_id              NUMBER(10) CONSTRAINT nn_notification_case_id NOT NULL,
  relative_id          NUMBER(10),
  channel              VARCHAR2(5) DEFAULT 'SMS' CONSTRAINT nn_notification_channel NOT NULL,
  recipient            VARCHAR2(120) CONSTRAINT nn_notification_recipient NOT NULL,
  message_text         VARCHAR2(500) CONSTRAINT nn_notification_message_text NOT NULL,
  status               VARCHAR2(10) DEFAULT 'PENDING' CONSTRAINT nn_notification_status NOT NULL,
  scheduled_at         TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_notification_scheduled_at NOT NULL,
  sent_at              TIMESTAMP
) TABLESPACE &v_proj._data;

SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION') ORDER BY table_name;
SPOOL OFF