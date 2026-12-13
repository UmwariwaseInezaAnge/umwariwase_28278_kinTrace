-- ============================================================================
-- 04_views.sql - Task 6: reporting, summary and protected views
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
SPOOL screenshots/04_04_views_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 6. Four views.

-- (1) REPORTING VIEW: joins six tables into one readable result for the administrator.
CREATE OR REPLACE VIEW vw_case_report AS
SELECT fc.case_id,
       dp.person_id,
       dp.full_name,
       dp.id_number,
       dp.gender,
       dp.age_min,
       dp.age_max,
       st.state_name        AS found_state,
       lo.municipality_or_zone AS found_municipality,
       fa.facility_name,
       fa.facility_type,
       fa.city              AS facility_city,
       fc.registered_at,
       fc.claim_status,
       fc.claimed_at
FROM   forensic_case   fc
JOIN   deceased_person dp ON dp.person_id   = fc.person_id
JOIN   location        lo ON lo.location_id = fc.location_id
JOIN   state           st ON st.state_id    = lo.state_id
JOIN   facility        fa ON fa.facility_id = fc.facility_id;

-- (2) SUMMARY VIEW (GROUP BY): cases per facility, split by claim status.
CREATE OR REPLACE VIEW vw_facility_summary AS
SELECT fa.facility_id,
       fa.facility_name,
       fa.facility_type,
       COUNT(fc.case_id)                                         AS total_cases,
       COUNT(CASE WHEN fc.claim_status = 'UNCLAIMED' THEN 1 END) AS unclaimed_cases,
       COUNT(CASE WHEN fc.claim_status = 'CLAIMED'   THEN 1 END) AS claimed_cases,
       MIN(fc.registered_at)                                     AS first_registration
FROM   facility fa
LEFT   JOIN forensic_case fc ON fc.facility_id = fa.facility_id
GROUP  BY fa.facility_id, fa.facility_name, fa.facility_type;

-- (3) PROTECTED VIEW, WITH READ ONLY: the only information a verified visitor may see
-- (name and hospital or mortuary). READ ONLY was chosen instead of WITH CHECK OPTION because
-- this view is for looking things up, never for changing data: no INSERT, UPDATE or DELETE
-- is possible through it, and it does not show identification numbers or relatives.
CREATE OR REPLACE VIEW vw_public_deceased_info AS
SELECT dp.person_id,
       dp.full_name,
       fa.facility_name,
       fa.facility_type,
       fa.city,
       fc.claim_status
FROM   forensic_case   fc
JOIN   deceased_person dp ON dp.person_id   = fc.person_id
JOIN   facility        fa ON fa.facility_id = fc.facility_id
WITH READ ONLY;

-- (4) WORK VIEW, WITH READ ONLY: unclaimed cases older than 24 hours with the number of
-- registered relatives. This is the list the automatic notification step works from (Phase V).
CREATE OR REPLACE VIEW vw_unclaimed_over_24h AS
SELECT fc.case_id,
       dp.person_id,
       dp.full_name,
       fa.facility_name,
       fc.registered_at,
       (SELECT COUNT(*) FROM deceased_relative dr WHERE dr.person_id = dp.person_id) AS relatives_registered
FROM   forensic_case   fc
JOIN   deceased_person dp ON dp.person_id   = fc.person_id
JOIN   facility        fa ON fa.facility_id = fc.facility_id
WHERE  fc.claim_status = 'UNCLAIMED'
AND    fc.registered_at < SYSTIMESTAMP - INTERVAL '24' HOUR
WITH READ ONLY;

PROMPT == Query each view (only first rows) ==
SELECT * FROM vw_case_report            WHERE ROWNUM <= 5;
SELECT * FROM vw_facility_summary       ORDER BY facility_id;
SELECT * FROM vw_public_deceased_info   WHERE ROWNUM <= 5;
SELECT * FROM vw_unclaimed_over_24h     WHERE ROWNUM <= 5;

PROMPT == Proof: a protected view rejects changes (expected ORA-42399) ==
DELETE FROM vw_public_deceased_info WHERE ROWNUM = 1;

SPOOL OFF
