-- ============================================================================
-- 08_pkg_kintrace_notify_body.sql - package body (explicit cursor, BULK COLLECT, FORALL)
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
SPOOL screenshots/05_08_pkg_notify_body_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PACKAGE BODY pkg_kintrace_notify AS

  -- PRIVATE: builds the text of the message. Not in the specification, so it cannot be called from outside.
  FUNCTION build_message (
    p_name     IN deceased_person.full_name%TYPE,
    p_facility IN facility.facility_name%TYPE,
    p_city     IN facility.city%TYPE
  ) RETURN VARCHAR2 IS
  BEGIN
    RETURN 'KinTrace: ' || p_name || ' has not been claimed and is held at ' || p_facility || ', ' || p_city
           || '. Please go there with your identification number.';
  END build_message;

  PROCEDURE generate_notifications (
    p_case_id  IN  forensic_case.case_id%TYPE DEFAULT NULL,
    p_dispatch IN  VARCHAR2                   DEFAULT 'N',
    p_created  OUT PLS_INTEGER,
    p_sent     OUT PLS_INTEGER
  ) IS
    -- Explicit cursor with a parameter: one row per (case, relative) that still needs a message.
    -- A person with fewer relatives than the rule requires is skipped.
    CURSOR c_due (cp_case_id forensic_case.case_id%TYPE) IS
      SELECT fc.case_id, r.relative_id, r.phone, dp.full_name, fa.facility_name, fa.city
      FROM   forensic_case   fc
      JOIN   deceased_person dp ON dp.person_id   = fc.person_id
      JOIN   facility        fa ON fa.facility_id = fc.facility_id
      JOIN   deceased_relative dr ON dr.person_id = dp.person_id
      JOIN   relative        r  ON r.relative_id  = dr.relative_id
      WHERE  fc.claim_status = pkg_kintrace_config.c_status_unclaimed
      AND    fc.registered_at <= SYSTIMESTAMP - NUMTODSINTERVAL(pkg_kintrace_config.c_notify_after_hours, 'HOUR')
      AND    (cp_case_id IS NULL OR fc.case_id = cp_case_id)
      AND    (SELECT COUNT(*) FROM deceased_relative x WHERE x.person_id = dp.person_id) >= pkg_kintrace_config.c_min_relatives
      AND    NOT EXISTS (SELECT 1 FROM notification n WHERE n.case_id = fc.case_id AND n.relative_id = r.relative_id)
      ORDER  BY fc.case_id, r.relative_id;

    TYPE t_case_ids IS TABLE OF forensic_case.case_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_rel_ids  IS TABLE OF relative.relative_id%TYPE   INDEX BY PLS_INTEGER;
    TYPE t_phones   IS TABLE OF relative.phone%TYPE         INDEX BY PLS_INTEGER;
    TYPE t_names    IS TABLE OF deceased_person.full_name%TYPE INDEX BY PLS_INTEGER;
    TYPE t_facs     IS TABLE OF facility.facility_name%TYPE INDEX BY PLS_INTEGER;
    TYPE t_cities   IS TABLE OF facility.city%TYPE          INDEX BY PLS_INTEGER;
    TYPE t_msgs     IS TABLE OF notification.message_text%TYPE INDEX BY PLS_INTEGER;

    l_case   t_case_ids;
    l_rel    t_rel_ids;
    l_phone  t_phones;
    l_name   t_names;
    l_fac    t_facs;
    l_city   t_cities;
    l_msg    t_msgs;
  BEGIN
    SAVEPOINT sp_generate;
    p_created := 0;
    p_sent    := 0;

    OPEN c_due(p_case_id);
    LOOP
      -- BULK COLLECT: fetch up to 500 rows in ONE round trip between the SQL and PL/SQL engines.
      FETCH c_due BULK COLLECT INTO l_case, l_rel, l_phone, l_name, l_fac, l_city
        LIMIT pkg_kintrace_config.c_batch_size;
      EXIT WHEN l_case.COUNT = 0;

      FOR i IN 1 .. l_case.COUNT LOOP
        l_msg(i) := build_message(l_name(i), l_fac(i), l_city(i));
      END LOOP;

      -- FORALL: send the whole batch of INSERTs to the SQL engine at once (much faster than a row-by-row loop).
      FORALL i IN 1 .. l_case.COUNT
        INSERT INTO notification (case_id, relative_id, channel, recipient, message_text, status)
        VALUES (l_case(i), l_rel(i), 'SMS', l_phone(i), l_msg(i), pkg_kintrace_config.c_notif_pending);
      p_created := p_created + SQL%ROWCOUNT;
    END LOOP;
    CLOSE c_due;

    IF UPPER(p_dispatch) = 'Y' THEN
      -- Simulated sending: KinTrace has no SMS gateway, so "sent" means the message is handed over.
      UPDATE notification
      SET    status = pkg_kintrace_config.c_notif_sent, sent_at = SYSTIMESTAMP
      WHERE  status = pkg_kintrace_config.c_notif_pending
      AND    (p_case_id IS NULL OR case_id = p_case_id);
      p_sent := SQL%ROWCOUNT;
    END IF;

    COMMIT;   -- the whole run is one unit of work
  EXCEPTION
    WHEN OTHERS THEN
      IF c_due%ISOPEN THEN CLOSE c_due; END IF;
      ROLLBACK TO SAVEPOINT sp_generate;
      p_created := 0;
      p_sent    := 0;
      RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'Notification run failed and was undone: ' || SQLERRM);
  END generate_notifications;

  PROCEDURE cancel_pending (
    p_case_id   IN  forensic_case.case_id%TYPE,
    p_cancelled OUT PLS_INTEGER
  ) IS
  BEGIN
    UPDATE notification
    SET    status = pkg_kintrace_config.c_notif_cancelled
    WHERE  case_id = p_case_id
    AND    status  = pkg_kintrace_config.c_notif_pending;
    p_cancelled := SQL%ROWCOUNT;
  EXCEPTION
    WHEN OTHERS THEN
      p_cancelled := 0;
      RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'cancel_pending failed: ' || SQLERRM);
  END cancel_pending;

END pkg_kintrace_notify;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('pkg_kintrace_notify') ORDER BY object_type;

SPOOL OFF
