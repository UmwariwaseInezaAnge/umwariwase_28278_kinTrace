
-- ============================================================================
-- phase6_audit_queries.sql - Phase VI Task 10: Audit and holiday queries
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
-- ============================================================================
-- Purpose:
-- Display audit activity, audit summaries and upcoming holidays.
--
-- IMPORTANT:
-- Run using the KINTRACE_ADMIN connection.
-- Correct PDB: I_28278_KINTRACE_DB
-- Execute using F5 (Run Script).
-- ============================================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ============================================================
PROMPT KINTRACE PHASE VI - AUDIT QUERIES
PROMPT ============================================================

PROMPT
PROMPT === ENVIRONMENT CHECK ===

SELECT
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CURRENT_PDB,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS CURRENT_USER
FROM DUAL;

PROMPT
PROMPT === QUERY 1: LATEST 20 AUDIT ATTEMPTS ===

SELECT
    audit_id,
    db_user,
    table_name,
    operation,
    result,
    reason,
    action_time,
    rows_affected
FROM (
    SELECT *
    FROM audit_log
    ORDER BY action_time DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT === QUERY 2: ALLOWED VS DENIED OPERATIONS ===

SELECT
    result,
    COUNT(*) AS total_attempts
FROM audit_log
GROUP BY result
ORDER BY result;

PROMPT
PROMPT === QUERY 3: REASONS FOR DENIED OPERATIONS ===

SELECT
    reason,
    COUNT(*) AS total_denied
FROM audit_log
WHERE result = 'DENIED'
GROUP BY reason
ORDER BY total_denied DESC;

PROMPT
PROMPT === QUERY 4: AUDIT ATTEMPTS PER USER ===

SELECT
    db_user,
    COUNT(*) AS total_attempts,
    SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END)
        AS allowed_attempts,
    SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END)
        AS denied_attempts
FROM audit_log
GROUP BY db_user
ORDER BY total_attempts DESC;

PROMPT
PROMPT === QUERY 5: ATTEMPTS PER TABLE AND OPERATION ===

SELECT
    table_name,
    operation,
    result,
    COUNT(*) AS total_attempts
FROM audit_log
GROUP BY table_name, operation, result
ORDER BY table_name, operation, result;

PROMPT
PROMPT === QUERY 6: DENIED ATTEMPTS BY OTHER USERS ===

SELECT
    db_user,
    table_name,
    operation,
    reason,
    action_time
FROM audit_log
WHERE result = 'DENIED'
  AND db_user <> SYS_CONTEXT('USERENV', 'SESSION_USER')
ORDER BY action_time DESC;

PROMPT
PROMPT === QUERY 7: ALLOWED FORENSIC_CASE CHANGES ===

SELECT
    audit_id,
    db_user,
    operation,
    result,
    rows_affected,
    action_time
FROM audit_log
WHERE table_name = 'FORENSIC_CASE'
  AND result = 'ALLOWED'
ORDER BY action_time DESC;

PROMPT
PROMPT === QUERY 8A: AUDIT SUMMARY VIEW ===

SELECT *
FROM vw_audit_summary
ORDER BY db_user, table_name, operation, result;

PROMPT
PROMPT === QUERY 8B: UPCOMING HOLIDAYS ===

SELECT
    holiday_date,
    holiday_name,
    weekday_name
FROM vw_upcoming_holidays
ORDER BY holiday_date;

PROMPT
PROMPT ============================================================
PROMPT END OF KINTRACE PHASE VI AUDIT QUERIES
PROMPT ============================================================
