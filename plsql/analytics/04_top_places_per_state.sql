-- ============================================================================
-- 04_top_places_per_state.sql - window function analysis
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase V)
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
SPOOL screenshots/05_analytics_04_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- BUSINESS QUESTION: In each state, which three places have the most cases?
-- WHAT THE WINDOW FUNCTION DOES / DECISION: ROW_NUMBER() OVER (PARTITION BY state): ranks places inside every state separately and keeps the top 3. Search teams can concentrate on those places.

SELECT state_name, municipality_or_zone, cases, place_rank
FROM  (SELECT st.state_name, NVL(lo.municipality_or_zone, '(not recorded)') AS municipality_or_zone, COUNT(*) AS cases,
              ROW_NUMBER() OVER (PARTITION BY st.state_name ORDER BY COUNT(*) DESC, lo.municipality_or_zone) AS place_rank
       FROM   forensic_case fc
       JOIN   location lo ON lo.location_id = fc.location_id
       JOIN   state st    ON st.state_id    = lo.state_id
       GROUP  BY st.state_name, lo.municipality_or_zone)
WHERE  place_rank <= 3
ORDER  BY state_name, place_rank;

SPOOL OFF
