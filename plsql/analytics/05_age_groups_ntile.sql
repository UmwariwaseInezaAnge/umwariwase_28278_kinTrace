-- ============================================================================
-- 05_age_groups_ntile.sql - window function analysis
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
SPOOL screenshots/05_analytics_05_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- BUSINESS QUESTION: Into four equal groups by age, what are the age limits of each group?
-- WHAT THE WINDOW FUNCTION DOES / DECISION: NTILE(4): splits the persons whose age is known into four equal groups. The identification team can see which age ranges are common and prepare the right checks (for example dental records for adults).

SELECT age_group, COUNT(*) AS persons, MIN(age_min) AS youngest, MAX(age_min) AS oldest
FROM  (SELECT age_min, NTILE(4) OVER (ORDER BY age_min) AS age_group
       FROM   deceased_person WHERE age_min IS NOT NULL)
GROUP  BY age_group
ORDER  BY age_group;

SPOOL OFF
