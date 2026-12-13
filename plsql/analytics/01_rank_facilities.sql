-- ============================================================================
-- 01_rank_facilities.sql - window function analysis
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
SPOOL screenshots/05_analytics_01_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- BUSINESS QUESTION: Which hospital or mortuary holds the most unclaimed bodies?
-- WHAT THE WINDOW FUNCTION DOES / DECISION: RANK / DENSE_RANK: rank facilities by unclaimed cases. A manager can decide which facility needs more storage or a visit first. RANK leaves a gap after a tie, DENSE_RANK does not.

SELECT facility_name, facility_type, unclaimed_cases,
       RANK()       OVER (ORDER BY unclaimed_cases DESC) AS rank_with_gaps,
       DENSE_RANK() OVER (ORDER BY unclaimed_cases DESC) AS rank_no_gaps
FROM   vw_facility_summary
ORDER  BY rank_with_gaps, facility_name;

SPOOL OFF
