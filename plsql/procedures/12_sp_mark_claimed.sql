-- ============================================================================
-- 12_sp_mark_claimed.sql - mark a body as claimed and cancel pending notifications (IN OUT parameter)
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
SPOOL screenshots/05_12_sp_mark_claimed_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_mark_claimed (
  p_case_id    IN     forensic_case.case_id%TYPE,
  p_claimed_at IN OUT forensic_case.claimed_at%TYPE,
  p_cancelled  OUT    PLS_INTEGER
) IS
  -- Administrator task: the body has been claimed. p_claimed_at is IN OUT: pass NULL to use the current time;
  -- the time that was really saved comes back. The status change and the cancellation of the PENDING
  -- notifications are ONE unit of work: both succeed or both are undone.
  v_status forensic_case.claim_status%TYPE;
  v_reg    forensic_case.registered_at%TYPE;
BEGIN
  SAVEPOINT sp_claim;
  p_cancelled := 0;

  -- FOR UPDATE locks the row so two administrators cannot claim the same case at the same time.
  SELECT claim_status, registered_at INTO v_status, v_reg
  FROM   forensic_case WHERE case_id = p_case_id FOR UPDATE;

  IF v_status = pkg_kintrace_config.c_status_claimed THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_already_claimed, 'Case ' || p_case_id || ' is already claimed.');
  END IF;
  IF p_claimed_at IS NULL THEN
    p_claimed_at := SYSTIMESTAMP;
  END IF;
  IF p_claimed_at < v_reg THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_bad_value, 'The claim time cannot be before the registration time.');
  END IF;

  UPDATE forensic_case
  SET    claim_status = pkg_kintrace_config.c_status_claimed, claimed_at = p_claimed_at
  WHERE  case_id = p_case_id;

  pkg_kintrace_notify.cancel_pending(p_case_id, p_cancelled);
  COMMIT;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_not_found, 'Case ' || p_case_id || ' does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_claim;
    p_cancelled := 0;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'sp_mark_claimed failed and was undone: ' || SQLERRM);
END sp_mark_claimed;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('sp_mark_claimed') ORDER BY object_type;

SPOOL OFF
