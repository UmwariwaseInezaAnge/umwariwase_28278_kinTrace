-- ============================================================================
-- 03_indexes.sql - Task 5: indexes on foreign keys and search columns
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
SPOOL screenshots/04_03_indexes_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 5. One line of justification per index. All indexes are stored in the Phase III index tablespace.
-- location.state_id is the first column of the unique index of uq_location_state_municipality, and deceased_relative.person_id is the first column of the primary key index, so both foreign keys are already indexed and no extra index is created.

-- FK: Join and delete-check on the birth-state foreign key.
CREATE INDEX idx_deceased_person_birth_state_id ON deceased_person (birth_state_id) TABLESPACE &v_proj._idx;
-- FK: Join and delete-check on the electoral-state foreign key.
CREATE INDEX idx_deceased_person_electoral_state_id ON deceased_person (electoral_state_id) TABLESPACE &v_proj._idx;
-- FK: Finds the cases of a person; avoids a full scan when a person is deleted.
CREATE INDEX idx_forensic_case_person_id ON forensic_case (person_id) TABLESPACE &v_proj._idx;
-- FK: Joins to LOCATION and reports by place.
CREATE INDEX idx_forensic_case_location_id ON forensic_case (location_id) TABLESPACE &v_proj._idx;
-- FK: Joins to FACILITY; lists the bodies held by a facility.
CREATE INDEX idx_forensic_case_facility_id ON forensic_case (facility_id) TABLESPACE &v_proj._idx;
-- FK: Marks of a person; cascade delete from the person.
CREATE INDEX idx_identifying_mark_person_id ON identifying_mark (person_id) TABLESPACE &v_proj._idx;
-- FK: Belongings of a case; cascade delete from the case.
CREATE INDEX idx_belonging_case_id ON belonging (case_id) TABLESPACE &v_proj._idx;
-- FK: Finds all persons linked to a relative (the verification step); person_id is already covered by the primary key index.
CREATE INDEX idx_deceased_relative_relative_id ON deceased_relative (relative_id) TABLESPACE &v_proj._idx;
-- FK: Notifications of a case; cascade delete from the case.
CREATE INDEX idx_notification_case_id ON notification (case_id) TABLESPACE &v_proj._idx;
-- FK: Notifications of a relative; SET NULL when the relative is deleted.
CREATE INDEX idx_notification_relative_id ON notification (relative_id) TABLESPACE &v_proj._idx;
-- FUNCTION-BASED: The visitor search finds a person by name without caring about upper/lower case: WHERE UPPER(full_name) = UPPER(:name) can use this index.
CREATE INDEX idx_deceased_person_upper_name ON deceased_person (UPPER(full_name)) TABLESPACE &v_proj._idx;
-- COMPOSITE: The 24-hour job looks for UNCLAIMED cases registered more than 24 hours ago.
CREATE INDEX idx_forensic_case_claim_registered ON forensic_case (claim_status, registered_at) TABLESPACE &v_proj._idx;
-- COMPOSITE: The sender looks for PENDING notifications that are due.
CREATE INDEX idx_notification_status_scheduled ON notification (status, scheduled_at) TABLESPACE &v_proj._idx;

PROMPT == Proof: indexes and their tablespace ==
SELECT index_name, table_name, index_type, uniqueness, tablespace_name
FROM   user_indexes
WHERE  table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')
ORDER  BY table_name, index_name;
SPOOL OFF