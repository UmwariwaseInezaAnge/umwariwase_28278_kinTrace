-- ============================================================================
-- 02_constraints.sql - Task 3/4: PK, UQ, CK and FK constraints with delete rules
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
SPOOL screenshots/04_02_constraints_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Every constraint is named (pk_, fk_, uq_, ck_) and ENABLED VALIDATE. Parents first so every FK finds its parent table.
-- Index of every PK/UQ is stored in the Phase III index tablespace.

PROMPT == STATE ==
ALTER TABLE state ADD CONSTRAINT pk_state PRIMARY KEY (state_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE state ADD CONSTRAINT uq_state_state_name UNIQUE (state_name)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;

PROMPT == LOCATION ==
ALTER TABLE location ADD CONSTRAINT pk_location PRIMARY KEY (location_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT uq_location_state_municipality UNIQUE (state_id, municipality_or_zone)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT fk_location_state FOREIGN KEY (state_id)
  REFERENCES state (state_id) ENABLE VALIDATE;

PROMPT == FACILITY ==
ALTER TABLE facility ADD CONSTRAINT pk_facility PRIMARY KEY (facility_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE facility ADD CONSTRAINT uq_facility_facility_name UNIQUE (facility_name)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE facility ADD CONSTRAINT ck_facility_facility_type CHECK (facility_type IN ('HOSPITAL','MORTUARY')) ENABLE VALIDATE;

PROMPT == DECEASED_PERSON ==
ALTER TABLE deceased_person ADD CONSTRAINT pk_deceased_person PRIMARY KEY (person_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT uq_deceased_person_id_number UNIQUE (id_number)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_id_number CHECK (REGEXP_LIKE(id_number, '^[0-9]{16}$')) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_gender CHECK (gender IN ('MASCULINO','FEMENINO','FEMENINO TRANS (MUJER TRANS)')) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_birth_year CHECK (birth_year BETWEEN 1900 AND 2026) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_age_min CHECK (age_min BETWEEN 0 AND 120) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_age_max CHECK (age_max BETWEEN 0 AND 120) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_age_range CHECK (age_min <= age_max) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT ck_deceased_person_height_m CHECK (height_m BETWEEN 0.30 AND 2.50) ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT fk_deceased_person_birth_state FOREIGN KEY (birth_state_id)
  REFERENCES state (state_id) ON DELETE SET NULL ENABLE VALIDATE;
ALTER TABLE deceased_person ADD CONSTRAINT fk_deceased_person_electoral_state FOREIGN KEY (electoral_state_id)
  REFERENCES state (state_id) ON DELETE SET NULL ENABLE VALIDATE;

PROMPT == FORENSIC_CASE ==
ALTER TABLE forensic_case ADD CONSTRAINT pk_forensic_case PRIMARY KEY (case_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_claim_status CHECK (claim_status IN ('UNCLAIMED','CLAIMED')) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_admission_year CHECK (admission_year BETWEEN 2005 AND 2026) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_admission_identity CHECK (admission_identity IN ('UNIDENTIFIED_AT_ADMISSION','NAME_SUPPRESSED')) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_capture_date CHECK (record_capture_date >= DATE '2005-01-01') ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_claim_consistency CHECK ((claim_status = 'CLAIMED' AND claimed_at IS NOT NULL) OR (claim_status = 'UNCLAIMED' AND claimed_at IS NULL)) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT ck_forensic_case_claimed_at CHECK (claimed_at IS NULL OR claimed_at >= registered_at) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT fk_forensic_case_person FOREIGN KEY (person_id)
  REFERENCES deceased_person (person_id) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT fk_forensic_case_location FOREIGN KEY (location_id)
  REFERENCES location (location_id) ENABLE VALIDATE;
ALTER TABLE forensic_case ADD CONSTRAINT fk_forensic_case_facility FOREIGN KEY (facility_id)
  REFERENCES facility (facility_id) ENABLE VALIDATE;

PROMPT == IDENTIFYING_MARK ==
ALTER TABLE identifying_mark ADD CONSTRAINT pk_identifying_mark PRIMARY KEY (mark_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE identifying_mark ADD CONSTRAINT ck_identifying_mark_mark_type CHECK (mark_type IN ('SIGN','SCAR','TATTOO')) ENABLE VALIDATE;
ALTER TABLE identifying_mark ADD CONSTRAINT fk_identifying_mark_person FOREIGN KEY (person_id)
  REFERENCES deceased_person (person_id) ON DELETE CASCADE ENABLE VALIDATE;

PROMPT == BELONGING ==
ALTER TABLE belonging ADD CONSTRAINT pk_belonging PRIMARY KEY (belonging_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE belonging ADD CONSTRAINT ck_belonging_belonging_type CHECK (belonging_type IN ('CLOTHING_OR_ACCESSORY','OTHER_OBJECT')) ENABLE VALIDATE;
ALTER TABLE belonging ADD CONSTRAINT fk_belonging_case FOREIGN KEY (case_id)
  REFERENCES forensic_case (case_id) ON DELETE CASCADE ENABLE VALIDATE;

PROMPT == RELATIVE ==
ALTER TABLE relative ADD CONSTRAINT pk_relative PRIMARY KEY (relative_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE relative ADD CONSTRAINT uq_relative_id_number UNIQUE (id_number)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE relative ADD CONSTRAINT ck_relative_id_number CHECK (REGEXP_LIKE(id_number, '^[0-9]{16}$')) ENABLE VALIDATE;
ALTER TABLE relative ADD CONSTRAINT ck_relative_phone CHECK (REGEXP_LIKE(phone, '^\+[0-9]{8,15}$')) ENABLE VALIDATE;
ALTER TABLE relative ADD CONSTRAINT ck_relative_email CHECK (email IS NULL OR email LIKE '%@%') ENABLE VALIDATE;

PROMPT == DECEASED_RELATIVE ==
ALTER TABLE deceased_relative ADD CONSTRAINT pk_deceased_relative PRIMARY KEY (person_id, relative_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE deceased_relative ADD CONSTRAINT ck_deceased_relative_relationship CHECK (relationship IN ('PARENT','CHILD','SPOUSE','SIBLING','OTHER')) ENABLE VALIDATE;
ALTER TABLE deceased_relative ADD CONSTRAINT fk_deceased_relative_person FOREIGN KEY (person_id)
  REFERENCES deceased_person (person_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE deceased_relative ADD CONSTRAINT fk_deceased_relative_relative FOREIGN KEY (relative_id)
  REFERENCES relative (relative_id) ENABLE VALIDATE;

PROMPT == NOTIFICATION ==
ALTER TABLE notification ADD CONSTRAINT pk_notification PRIMARY KEY (notification_id)
  USING INDEX TABLESPACE &v_proj._idx ENABLE VALIDATE;
ALTER TABLE notification ADD CONSTRAINT ck_notification_channel CHECK (channel IN ('SMS','EMAIL')) ENABLE VALIDATE;
ALTER TABLE notification ADD CONSTRAINT ck_notification_status CHECK (status IN ('PENDING','SENT','CANCELLED','FAILED')) ENABLE VALIDATE;
ALTER TABLE notification ADD CONSTRAINT ck_notification_sent_at CHECK ((status = 'SENT' AND sent_at IS NOT NULL) OR (status <> 'SENT' AND sent_at IS NULL)) ENABLE VALIDATE;
ALTER TABLE notification ADD CONSTRAINT fk_notification_case FOREIGN KEY (case_id)
  REFERENCES forensic_case (case_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE notification ADD CONSTRAINT fk_notification_relative FOREIGN KEY (relative_id)
  REFERENCES relative (relative_id) ON DELETE SET NULL ENABLE VALIDATE;

PROMPT == Identity columns get a system-named NOT NULL constraint. Rename it to follow our naming rule ==
BEGIN
  FOR r IN (SELECT c.table_name, c.constraint_name, cc.column_name
            FROM   user_constraints c
            JOIN   user_cons_columns cc ON cc.constraint_name = c.constraint_name AND cc.table_name = c.table_name
            WHERE  c.constraint_type = 'C'
            AND    c.generated = 'GENERATED NAME'
            AND    c.table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')) LOOP
    EXECUTE IMMEDIATE 'ALTER TABLE ' || r.table_name || ' RENAME CONSTRAINT ' || r.constraint_name
                      || ' TO nn_' || LOWER(r.table_name) || '_' || LOWER(r.column_name);
  END LOOP;
END;
/

PROMPT == Proof: no system-generated constraint names are left (expected 0) ==
SELECT COUNT(*) AS system_named_constraints
FROM   user_constraints
WHERE  generated = 'GENERATED NAME' AND table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION');

PROMPT == Proof: all constraints are ENABLED and VALIDATED ==
SELECT table_name, constraint_name, constraint_type, status, validated
FROM   user_constraints
WHERE  table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')
ORDER  BY table_name, constraint_type, constraint_name;
SPOOL OFF