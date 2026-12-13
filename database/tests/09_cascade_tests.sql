-- ============================================================================
-- 09_cascade_tests.sql - Task 4: NO ACTION, CASCADE and SET NULL demonstrations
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
SPOOL screenshots/04_09_cascade_tests_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 4: demonstrate NO ACTION, ON DELETE CASCADE and ON DELETE SET NULL.
-- All test rows use the identification numbers 9999999999999991..9 and are removed by the final ROLLBACK.
WHENEVER SQLERROR CONTINUE
SET AUTOCOMMIT OFF

PROMPT
PROMPT ===== A. NO ACTION: delete a person who has a case (must be refused) =====
-- Expected: ORA-02292: integrity constraint (...FK_FORENSIC_CASE_PERSON) violated - child record found
DELETE FROM deceased_person WHERE person_id = (SELECT MIN(person_id) FROM forensic_case);

PROMPT == NO ACTION: delete a facility that holds bodies (must be refused) ==
-- Expected: ORA-02292 ... FK_FORENSIC_CASE_FACILITY
DELETE FROM facility WHERE facility_id = (SELECT MIN(facility_id) FROM forensic_case);

PROMPT
PROMPT ===== B. CASCADE: delete a person -> marks and relative links are deleted too =====
INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('Cascade Test', '9999999999999991', 'MASCULINO');
INSERT INTO identifying_mark (person_id, mark_type) SELECT person_id, 'TATTOO' FROM deceased_person WHERE id_number = '9999999999999991';
INSERT INTO identifying_mark (person_id, mark_type) SELECT person_id, 'SCAR'   FROM deceased_person WHERE id_number = '9999999999999991';
INSERT INTO deceased_relative (person_id, relative_id, relationship)
SELECT p.person_id, (SELECT MIN(relative_id) FROM relative), 'OTHER' FROM deceased_person p WHERE p.id_number = '9999999999999991';

PROMPT -- BEFORE the delete (expected: 1 person, 2 marks, 1 link)
SELECT (SELECT COUNT(*) FROM deceased_person   WHERE id_number = '9999999999999991') AS persons,
       (SELECT COUNT(*) FROM identifying_mark  WHERE person_id = (SELECT person_id FROM deceased_person WHERE id_number = '9999999999999991')) AS marks,
       (SELECT COUNT(*) FROM deceased_relative WHERE person_id = (SELECT person_id FROM deceased_person WHERE id_number = '9999999999999991')) AS links
FROM dual;

DELETE FROM deceased_person WHERE id_number = '9999999999999991';

PROMPT -- AFTER the delete (expected: 0, 0, 0 and the relative itself still exists)
SELECT (SELECT COUNT(*) FROM deceased_person   WHERE id_number = '9999999999999991') AS persons,
       (SELECT COUNT(*) FROM identifying_mark  WHERE mark_type IN ('TATTOO','SCAR') AND person_id NOT IN (SELECT person_id FROM deceased_person)) AS orphan_marks,
       (SELECT COUNT(*) FROM deceased_relative WHERE person_id NOT IN (SELECT person_id FROM deceased_person)) AS orphan_links,
       (SELECT COUNT(*) FROM relative) AS relatives_still_there
FROM dual;

PROMPT
PROMPT ===== C. CASCADE: delete a case -> belongings and notifications are deleted too =====
INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('Case Test', '9999999999999992', 'FEMENINO');
INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date)
SELECT person_id, (SELECT MIN(location_id) FROM location), (SELECT MIN(facility_id) FROM facility), DATE '2026-07-01'
FROM   deceased_person WHERE id_number = '9999999999999992';
INSERT INTO belonging (case_id, belonging_type)
SELECT fc.case_id, 'CLOTHING_OR_ACCESSORY' FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '9999999999999992';
INSERT INTO notification (case_id, relative_id, channel, recipient, message_text)
SELECT fc.case_id, (SELECT MIN(relative_id) FROM relative), 'SMS', '+250780000000', 'Test message'
FROM   forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '9999999999999992';

PROMPT -- BEFORE the delete (expected: 1 case, 1 belonging, 1 notification)
SELECT (SELECT COUNT(*) FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '9999999999999992') AS cases,
       (SELECT COUNT(*) FROM belonging)   AS belongings_total,
       (SELECT COUNT(*) FROM notification) AS notifications_total
FROM dual;

DELETE FROM forensic_case WHERE person_id = (SELECT person_id FROM deceased_person WHERE id_number = '9999999999999992');

PROMPT -- AFTER the delete (expected: 0 cases; belongings_total and notifications_total each one lower)
SELECT (SELECT COUNT(*) FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '9999999999999992') AS cases,
       (SELECT COUNT(*) FROM belonging)   AS belongings_total,
       (SELECT COUNT(*) FROM notification) AS notifications_total
FROM dual;

PROMPT
PROMPT ===== D. SET NULL: delete a relative -> the notification stays, relative_id becomes NULL =====
INSERT INTO deceased_person (full_name, id_number, gender) VALUES ('Setnull Test', '9999999999999993', 'MASCULINO');
INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date)
SELECT person_id, (SELECT MIN(location_id) FROM location), (SELECT MIN(facility_id) FROM facility), DATE '2026-07-01'
FROM   deceased_person WHERE id_number = '9999999999999993';
INSERT INTO relative (full_name, id_number, phone) VALUES ('Setnull Relative', '9999999999999994', '+250780000001');
INSERT INTO deceased_relative (person_id, relative_id, relationship)
SELECT p.person_id, r.relative_id, 'SIBLING' FROM deceased_person p, relative r
WHERE  p.id_number = '9999999999999993' AND r.id_number = '9999999999999994';
INSERT INTO notification (case_id, relative_id, channel, recipient, message_text)
SELECT fc.case_id, r.relative_id, 'SMS', '+250780000001', 'Set null test'
FROM   forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id, relative r
WHERE  p.id_number = '9999999999999993' AND r.id_number = '9999999999999994';

PROMPT -- First try to delete the relative while a link exists (NO ACTION, expected ORA-02292 ... FK_DECEASED_RELATIVE_RELATIVE)
DELETE FROM relative WHERE id_number = '9999999999999994';

PROMPT -- Remove the link, then delete the relative
DELETE FROM deceased_relative WHERE relative_id = (SELECT relative_id FROM relative WHERE id_number = '9999999999999994');
SELECT message_text, relative_id, recipient, status FROM notification WHERE message_text = 'Set null test';
DELETE FROM relative WHERE id_number = '9999999999999994';
PROMPT -- AFTER (expected: the notification row is still there, relative_id is NULL, recipient is kept)
SELECT message_text, relative_id, recipient, status FROM notification WHERE message_text = 'Set null test';

PROMPT
PROMPT ===== E. SET NULL: delete a state -> birth_state_id of the person becomes NULL =====
INSERT INTO state (state_name) VALUES ('TEST STATE');
INSERT INTO deceased_person (full_name, id_number, gender, birth_state_id)
SELECT 'State Test', '9999999999999995', 'MASCULINO', state_id FROM state WHERE state_name = 'TEST STATE';
SELECT id_number, birth_state_id FROM deceased_person WHERE id_number = '9999999999999995';
DELETE FROM state WHERE state_name = 'TEST STATE';
PROMPT -- AFTER (expected: the person is still there and birth_state_id is NULL)
SELECT id_number, birth_state_id FROM deceased_person WHERE id_number = '9999999999999995';

PROMPT
PROMPT == Undo all test rows ==
ROLLBACK;
SELECT COUNT(*) AS test_rows_left FROM deceased_person WHERE id_number LIKE '999999999999999%';
SPOOL OFF
