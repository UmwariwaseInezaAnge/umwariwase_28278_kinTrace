-- ============================================================================
-- 11_sp_verify_visitor.sql - visitor search and identity verification (read only)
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
SPOOL screenshots/05_11_sp_verify_visitor_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_verify_visitor (
  p_search      IN  VARCHAR2,
  p_visitor_id  IN  VARCHAR2,
  p_result      OUT VARCHAR2,
  p_full_name   OUT deceased_person.full_name%TYPE,
  p_location    OUT VARCHAR2
) IS
  -- Visitor task (no account, no login): search by name or identification number, then prove identity with the
  -- visitor's own identification number. p_result is GRANTED, DENIED, NOT_FOUND or AMBIGUOUS.
  -- Information is returned only when GRANTED. Reads only, so there is nothing to COMMIT.
  e_not_found EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_not_found, -20003);
  e_ambiguous EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_ambiguous, -20004);
  v_person deceased_person.person_id%TYPE;
BEGIN
  p_result := NULL; p_full_name := NULL; p_location := NULL;
  v_person := fn_find_person(p_search);

  IF fn_is_relative_verified(v_person, p_visitor_id) = 'Y' THEN
    SELECT full_name INTO p_full_name FROM deceased_person WHERE person_id = v_person;
    p_location := fn_facility_text(v_person);
    p_result   := 'GRANTED';
  ELSE
    p_result := 'DENIED';
  END IF;
EXCEPTION
  WHEN e_not_found THEN
    p_result := 'NOT_FOUND';
  WHEN e_ambiguous THEN
    p_result := 'AMBIGUOUS';
  WHEN OTHERS THEN
    p_result := NULL; p_full_name := NULL; p_location := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'sp_verify_visitor failed: ' || SQLERRM);
END sp_verify_visitor;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('sp_verify_visitor') ORDER BY object_type;

SPOOL OFF
