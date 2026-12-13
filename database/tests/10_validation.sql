-- ============================================================================
-- 10_validation.sql - Task 10: row counts, orphans, constraint status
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
SPOOL screenshots/04_10_validation_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 10. Validation of the loaded data.

PROMPT == 1. Row counts: staging versus tables ==
SELECT (SELECT COUNT(*) FROM stg_deceased_raw)   AS staging_raw,
       (SELECT COUNT(*) FROM stg_deceased_clean) AS staging_clean,
       (SELECT COUNT(*) FROM deceased_person)    AS deceased_person,
       (SELECT COUNT(*) FROM forensic_case)      AS forensic_case
FROM dual;

PROMPT == Explanation of the difference: raw - clean = duplicate rows removed in step 7 of the cleaning log ==
SELECT step_no, step_name, rows_changed FROM cleaning_log WHERE step_name LIKE 'Exact duplicate%' OR step_name LIKE 'Rows left%';

PROMPT == Marks and belongings versus the staging columns ==
SELECT (SELECT COUNT(particular_signs) + COUNT(scars) + COUNT(tattoos) FROM stg_deceased_clean) AS marks_in_staging,
       (SELECT COUNT(*) FROM identifying_mark) AS rows_in_identifying_mark,
       (SELECT COUNT(clothing) + COUNT(objects) FROM stg_deceased_clean) AS belongings_in_staging,
       (SELECT COUNT(*) FROM belonging) AS rows_in_belonging
FROM dual;

PROMPT == 2. Orphan checks: every child row must have its parent (all expected 0) ==
SELECT 'location without state'                   AS check_name, COUNT(*) AS orphans FROM location l           WHERE NOT EXISTS (SELECT 1 FROM state s WHERE s.state_id = l.state_id)
UNION ALL SELECT 'case without person',            COUNT(*) FROM forensic_case fc      WHERE NOT EXISTS (SELECT 1 FROM deceased_person p WHERE p.person_id = fc.person_id)
UNION ALL SELECT 'case without location',          COUNT(*) FROM forensic_case fc      WHERE NOT EXISTS (SELECT 1 FROM location l WHERE l.location_id = fc.location_id)
UNION ALL SELECT 'case without facility',          COUNT(*) FROM forensic_case fc      WHERE NOT EXISTS (SELECT 1 FROM facility f WHERE f.facility_id = fc.facility_id)
UNION ALL SELECT 'mark without person',            COUNT(*) FROM identifying_mark m    WHERE NOT EXISTS (SELECT 1 FROM deceased_person p WHERE p.person_id = m.person_id)
UNION ALL SELECT 'belonging without case',         COUNT(*) FROM belonging b           WHERE NOT EXISTS (SELECT 1 FROM forensic_case fc WHERE fc.case_id = b.case_id)
UNION ALL SELECT 'link without person',            COUNT(*) FROM deceased_relative dr  WHERE NOT EXISTS (SELECT 1 FROM deceased_person p WHERE p.person_id = dr.person_id)
UNION ALL SELECT 'link without relative',          COUNT(*) FROM deceased_relative dr  WHERE NOT EXISTS (SELECT 1 FROM relative r WHERE r.relative_id = dr.relative_id);

PROMPT == Business rule: every deceased person has at least 3 relatives (expected 0 persons with fewer) ==
SELECT COUNT(*) AS persons_with_fewer_than_3_relatives
FROM   deceased_person p
WHERE  (SELECT COUNT(*) FROM deceased_relative dr WHERE dr.person_id = p.person_id) < 3;

PROMPT == 3. All constraints ENABLED and VALIDATED (expected 0 rows below) ==
SELECT table_name, constraint_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')
AND    (status <> 'ENABLED' OR validated <> 'VALIDATED');

PROMPT == Count of constraints by type ==
SELECT constraint_type, COUNT(*) AS how_many, MIN(status) AS min_status, MAX(validated) AS validated
FROM   user_constraints
WHERE  table_name IN ('STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE','IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION')
GROUP  BY constraint_type ORDER BY constraint_type;

PROMPT == 4. Row count of every table (main tables should have 100 to 500+ rows) ==
SELECT 'STATE' AS table_name, COUNT(*) AS row_count FROM state
UNION ALL SELECT 'LOCATION', COUNT(*) FROM location
UNION ALL SELECT 'FACILITY', COUNT(*) FROM facility
UNION ALL SELECT 'DECEASED_PERSON', COUNT(*) FROM deceased_person
UNION ALL SELECT 'FORENSIC_CASE', COUNT(*) FROM forensic_case
UNION ALL SELECT 'IDENTIFYING_MARK', COUNT(*) FROM identifying_mark
UNION ALL SELECT 'BELONGING', COUNT(*) FROM belonging
UNION ALL SELECT 'RELATIVE', COUNT(*) FROM relative
UNION ALL SELECT 'DECEASED_RELATIVE', COUNT(*) FROM deceased_relative
UNION ALL SELECT 'NOTIFICATION', COUNT(*) FROM notification;

PROMPT == 5. Invalid objects (expected none) ==
SELECT object_name, object_type, status FROM user_objects WHERE status <> 'VALID';

PROMPT == 6. Data quality results after loading ==
SELECT claim_status, COUNT(*) AS cases FROM forensic_case GROUP BY claim_status;
SELECT COUNT(*) AS persons_with_age FROM deceased_person WHERE age_min IS NOT NULL;
SELECT MIN(height_m) AS min_height, MAX(height_m) AS max_height FROM deceased_person;
SELECT MIN(admission_year) AS first_year, MAX(admission_year) AS last_year FROM forensic_case;
SPOOL OFF
