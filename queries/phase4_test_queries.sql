-- ============================================================================
-- phase4_test_queries.sql - Task 10: joins, GROUP BY, subqueries and views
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
SPOOL screenshots/04_queries_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 10: test queries - joins, GROUP BY, subqueries and views.

PROMPT == JOIN 1: case report (6 tables) ==
SELECT dp.full_name, dp.gender, st.state_name AS found_state, lo.municipality_or_zone, fa.facility_name, fc.claim_status
FROM   forensic_case fc
JOIN   deceased_person dp ON dp.person_id = fc.person_id
JOIN   location lo        ON lo.location_id = fc.location_id
JOIN   state st           ON st.state_id = lo.state_id
JOIN   facility fa        ON fa.facility_id = fc.facility_id
WHERE  ROWNUM <= 10;

PROMPT == JOIN 2: a deceased person with all registered relatives (the verification list) ==
SELECT dp.full_name AS deceased, dp.id_number AS deceased_id, r.full_name AS relative, r.id_number AS relative_id, dr.relationship
FROM   deceased_person dp
JOIN   deceased_relative dr ON dr.person_id = dp.person_id
JOIN   relative r           ON r.relative_id = dr.relative_id
WHERE  dp.person_id = (SELECT MIN(person_id) FROM deceased_person);

PROMPT == GROUP BY 1: cases per state where the body was found ==
SELECT st.state_name, COUNT(*) AS cases
FROM   forensic_case fc JOIN location lo ON lo.location_id = fc.location_id JOIN state st ON st.state_id = lo.state_id
GROUP  BY st.state_name ORDER BY cases DESC;

PROMPT == GROUP BY 2: cases per facility and per gender, with HAVING ==
SELECT fa.facility_name, dp.gender, COUNT(*) AS cases
FROM   forensic_case fc JOIN facility fa ON fa.facility_id = fc.facility_id JOIN deceased_person dp ON dp.person_id = fc.person_id
GROUP  BY fa.facility_name, dp.gender HAVING COUNT(*) > 5 ORDER BY fa.facility_name, dp.gender;

PROMPT == GROUP BY 3: relatives per deceased person (how many persons have 3 and how many have 4) ==
SELECT relatives, COUNT(*) AS persons
FROM  (SELECT person_id, COUNT(*) AS relatives FROM deceased_relative GROUP BY person_id)
GROUP  BY relatives ORDER BY relatives;

PROMPT == SUBQUERY 1: persons found in the state with the most cases ==
SELECT COUNT(*) AS persons_in_top_state
FROM   forensic_case fc JOIN location lo ON lo.location_id = fc.location_id
WHERE  lo.state_id = (SELECT state_id FROM (SELECT lo2.state_id, COUNT(*) c FROM forensic_case fc2 JOIN location lo2 ON lo2.location_id = fc2.location_id
                                            GROUP BY lo2.state_id ORDER BY c DESC) WHERE ROWNUM = 1);

PROMPT == SUBQUERY 2: relatives linked to more than one deceased person ==
SELECT r.full_name, r.id_number, (SELECT COUNT(*) FROM deceased_relative dr WHERE dr.relative_id = r.relative_id) AS deceased_linked
FROM   relative r
WHERE  r.relative_id IN (SELECT relative_id FROM deceased_relative GROUP BY relative_id HAVING COUNT(*) > 1)
AND    ROWNUM <= 10;

PROMPT == SUBQUERY 3: persons taller than the average height ==
SELECT COUNT(*) AS taller_than_average FROM deceased_person WHERE height_m > (SELECT AVG(height_m) FROM deceased_person);

PROMPT == VIEWS ==
SELECT * FROM vw_case_report          WHERE ROWNUM <= 5;
SELECT * FROM vw_facility_summary     ORDER BY facility_id;
SELECT * FROM vw_public_deceased_info WHERE ROWNUM <= 5;
SELECT COUNT(*) AS cases_older_than_24h FROM vw_unclaimed_over_24h;
SPOOL OFF
