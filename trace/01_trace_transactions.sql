-- ============================================================================
-- 01_trace_transactions.sql - Task 5: SQL Trace of two different transactions
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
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
SPOOL screenshots/06_trace_transactions_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


-- Task 5. Two DIFFERENT transactions are traced, each in its own session so each gets its own trace file:
--   Transaction 1 = REGISTRATION: sp_register_deceased (a person, a case and 3 relatives: many small single-row statements).
--   Transaction 2 = BULK NOTIFICATION: pkg_kintrace_notify.generate_notifications for all overdue cases (one cursor, BULK COLLECT, FORALL).
-- DML is only allowed on weekends/holidays, so each session first pretends it is a Sunday (owner only, session only).

PROMPT ===== TRANSACTION 1: registration (session 1) =====
EXEC pkg_kintrace_rules.set_test_date(DATE '2026-12-13');
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'KT_TX1_REGISTER';
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

DECLARE
  v_rels   pkg_kintrace_config.t_relative_tab;
  v_person deceased_person.person_id%TYPE;
  v_case   forensic_case.case_id%TYPE;
  v_loc    location.location_id%TYPE;
  v_fac    facility.facility_id%TYPE;
BEGIN
  SELECT MIN(location_id) INTO v_loc FROM location;
  SELECT MIN(facility_id) INTO v_fac FROM facility;
  FOR i IN 1 .. 3 LOOP
    v_rels(i).full_name := 'Trace Relative ' || i; v_rels(i).id_number := '777777777777772' || i;
    v_rels(i).phone := '+25078000077' || i; v_rels(i).email := NULL; v_rels(i).relationship := 'OTHER';
  END LOOP;
  sp_register_deceased('Trace Person One', '7777777777777720', 'MASCULINO', v_loc, v_fac, v_rels, v_person, v_case);
  DBMS_OUTPUT.PUT_LINE('Registered person_id ' || v_person || ', case_id ' || v_case);
END;
/
EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;
PROMPT == The trace file of session 1 (give this file to TKPROF) ==
COLUMN trace_file FORMAT A150
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

PROMPT == Clean up the test person (still pretending it is a Sunday) ==
DELETE FROM forensic_case WHERE person_id = (SELECT person_id FROM deceased_person WHERE id_number = '7777777777777720');
DELETE FROM deceased_person WHERE id_number = '7777777777777720';
DELETE FROM relative WHERE id_number LIKE '777777777777772%';
COMMIT;
EXEC pkg_kintrace_rules.clear_test_date;

PROMPT
PROMPT ===== TRANSACTION 2: bulk notification (session 2) =====
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'KT_TX2_BULK';
-- Start from a clean notification table so the run has the same work every time (NOTIFICATION is not a protected table).
DELETE FROM notification;
COMMIT;
EXEC DBMS_MONITOR.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

DECLARE
  v_created PLS_INTEGER; v_sent PLS_INTEGER;
BEGIN
  pkg_kintrace_notify.generate_notifications(p_case_id => NULL, p_dispatch => 'Y', p_created => v_created, p_sent => v_sent);
  DBMS_OUTPUT.PUT_LINE('Notifications created: ' || v_created || ', marked SENT: ' || v_sent);
END;
/
EXEC DBMS_MONITOR.SESSION_TRACE_DISABLE;
PROMPT == The trace file of session 2 ==
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
SELECT COUNT(*) AS notifications_now, SUM(CASE WHEN status = 'SENT' THEN 1 ELSE 0 END) AS sent FROM notification;
PROMPT Optional clean up after the trace is saved:  DELETE FROM notification; COMMIT;

SPOOL OFF
