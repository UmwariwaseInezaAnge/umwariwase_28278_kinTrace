-- ============================================================================
-- 04_test_package_and_claim.sql - tests of the package and sp_mark_claimed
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
SPOOL screenshots/05_test_04_package_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

DECLARE
  v_act     VARCHAR2(300);
  v_created PLS_INTEGER;
  v_sent    PLS_INTEGER;
  v_cancel  PLS_INTEGER;
  v_ts      forensic_case.claimed_at%TYPE;
  v_c1 forensic_case.case_id%TYPE;
  v_c2 forensic_case.case_id%TYPE;
  v_c3 forensic_case.case_id%TYPE;
  v_c4 forensic_case.case_id%TYPE;
  v_reg forensic_case.registered_at%TYPE;
BEGIN
  SELECT fc.case_id INTO v_c1 FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '8888888888888801';
  SELECT fc.case_id INTO v_c2 FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '8888888888888802';
  SELECT fc.case_id INTO v_c3 FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '8888888888888803';
  SELECT fc.case_id INTO v_c4 FROM forensic_case fc JOIN deceased_person p ON p.person_id = fc.person_id WHERE p.id_number = '8888888888888804';
  -- pkg_kintrace_notify.generate_notifications (explicit cursor + BULK COLLECT + FORALL)
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c1, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'NORMAL', 'case 30 h old, 4 relatives (T1 got a 4th in test 03): 4 messages created', '4', v_act);
  SELECT TO_CHAR((SELECT COUNT(*) FROM notification WHERE case_id = v_c1 AND status = 'PENDING')) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'NORMAL', 'messages are PENDING', '4', v_act);
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c1, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'EDGE', 'second run for the same case creates nothing (no duplicate messages)', '0', v_act);
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c2, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'EDGE', 'person with only 2 relatives is skipped', '0', v_act);
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c4, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'EDGE', 'case registered 23 h 59 min ago: not due yet', '0', v_act);
  UPDATE forensic_case SET registered_at = SYSTIMESTAMP - INTERVAL '24' HOUR - INTERVAL '1' MINUTE WHERE case_id = v_c4;
  COMMIT;
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c4, p_dispatch => 'Y', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'EDGE', 'same case 24 h 01 min ago: 3 messages created', '3', v_act);
  SELECT TO_CHAR(v_sent) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'NORMAL', 'dispatch = Y: 3 messages marked SENT', '3', v_act);
  SELECT TO_CHAR((SELECT COUNT(*) FROM notification WHERE case_id = v_c4 AND status = 'SENT' AND sent_at IS NOT NULL)) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'NORMAL', 'status SENT in the table', '3', v_act);
  pkg_kintrace_notify.generate_notifications(p_case_id => v_c3, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'INVALID', 'already claimed case gets no message', '0', v_act);
  pkg_kintrace_notify.generate_notifications(p_case_id => -1, p_dispatch => 'N', p_created => v_created, p_sent => v_sent);
  SELECT TO_CHAR(v_created) INTO v_act FROM dual;
  sp_test_record('generate_notifications', 'INVALID', 'case that does not exist: nothing created, no error', '0', v_act);
  -- sp_mark_claimed
  v_ts := NULL;
  sp_mark_claimed(v_c1, v_ts, v_cancel);
  SELECT TO_CHAR(CASE WHEN v_ts IS NOT NULL THEN 1 ELSE 0 END) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'NORMAL', 'claim with NULL time: the time used is returned (IN OUT)', '1', v_act);
  SELECT TO_CHAR((SELECT claim_status FROM forensic_case WHERE case_id = v_c1)) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'NORMAL', 'status is now CLAIMED', 'CLAIMED', v_act);
  SELECT TO_CHAR(v_cancel) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'NORMAL', 'the 4 PENDING notifications were cancelled', '4', v_act);
  SELECT TO_CHAR((SELECT COUNT(*) FROM notification WHERE case_id = v_c1 AND status = 'PENDING')) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'NORMAL', 'no PENDING notification is left', '0', v_act);
  v_ts := NULL;
  sp_mark_claimed(v_c4, v_ts, v_cancel);
  SELECT TO_CHAR(v_cancel) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'EDGE', 'claim a case whose messages were already SENT: nothing to cancel', '0', v_act);
  SELECT TO_CHAR((SELECT COUNT(*) FROM notification WHERE case_id = v_c4 AND status = 'SENT')) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'EDGE', 'SENT messages stay SENT', '3', v_act);
  SELECT registered_at INTO v_reg FROM forensic_case WHERE case_id = v_c2;
  BEGIN
    v_ts := v_reg - INTERVAL '1' HOUR; sp_mark_claimed(v_c2, v_ts, v_cancel);
    sp_test_record('sp_mark_claimed', 'INVALID', 'claim time one hour BEFORE registration', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('sp_mark_claimed', 'INVALID', 'claim time one hour BEFORE registration', '-20007', TO_CHAR(SQLCODE));
  END;
  SELECT TO_CHAR((SELECT claim_status FROM forensic_case WHERE case_id = v_c2)) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'INVALID', 'refused claim leaves the case UNCLAIMED', 'UNCLAIMED', v_act);
  v_ts := v_reg;
  sp_mark_claimed(v_c2, v_ts, v_cancel);
  SELECT TO_CHAR((SELECT claim_status FROM forensic_case WHERE case_id = v_c2)) INTO v_act FROM dual;
  sp_test_record('sp_mark_claimed', 'EDGE', 'claim time exactly equal to registration time is allowed', 'CLAIMED', v_act);
  BEGIN
    v_ts := NULL; sp_mark_claimed(v_c1, v_ts, v_cancel);
    sp_test_record('sp_mark_claimed', 'INVALID', 'claim the same case twice', '-20006', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('sp_mark_claimed', 'INVALID', 'claim the same case twice', '-20006', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_ts := NULL; sp_mark_claimed(-1, v_ts, v_cancel);
    sp_test_record('sp_mark_claimed', 'INVALID', 'case that does not exist', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('sp_mark_claimed', 'INVALID', 'case that does not exist', '-20003', TO_CHAR(SQLCODE));
  END;
END;
/

SPOOL OFF
