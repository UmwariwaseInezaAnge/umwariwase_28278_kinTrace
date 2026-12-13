-- ============================================================================
-- 03_daily_change_lag_lead.sql - window function analysis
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
SPOOL screenshots/05_analytics_03_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- BUSINESS QUESTION: Is today busier or quieter than the day before, and what comes next?
-- WHAT THE WINDOW FUNCTION DOES / DECISION: LAG / LEAD: compare each day with the previous and the next day. A sudden rise (positive change) tells the team to expect more families asking for information.

SELECT capture_day, registered,
       LAG(registered)  OVER (ORDER BY capture_day)              AS previous_day,
       registered - LAG(registered) OVER (ORDER BY capture_day)  AS change_from_previous,
       LEAD(registered) OVER (ORDER BY capture_day)              AS next_day
FROM  (SELECT TRUNC(record_capture_date) AS capture_day, COUNT(*) AS registered
       FROM   forensic_case GROUP BY TRUNC(record_capture_date))
ORDER  BY capture_day;

SPOOL OFF
