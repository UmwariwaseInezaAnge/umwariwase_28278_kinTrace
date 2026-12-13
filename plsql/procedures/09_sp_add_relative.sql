-- ============================================================================
-- 09_sp_add_relative.sql - add a relative to a deceased person (IN and OUT parameters)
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
SPOOL screenshots/05_09_sp_add_relative_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_add_relative (
  p_person_id    IN  deceased_person.person_id%TYPE,
  p_full_name    IN  relative.full_name%TYPE,
  p_id_number    IN  relative.id_number%TYPE,
  p_phone        IN  relative.phone%TYPE,
  p_relationship IN  deceased_relative.relationship%TYPE,
  p_relative_id  OUT relative.relative_id%TYPE,
  p_email        IN  relative.email%TYPE DEFAULT NULL
) IS
  -- Administrator task: register a relative of a deceased person. A relative who is already known (same
  -- identification number) is re-used and only linked. This HELPER does not COMMIT: the caller decides.
  e_parent_missing EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_parent_missing, -2291);   -- ORA-02291 foreign key: person does not exist
  e_check_failed   EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_failed, -2290);     -- ORA-02290 check constraint violated
BEGIN
  IF fn_is_valid_id(p_id_number) = 'N' THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_invalid_id,
                            'The relative identification number must be exactly ' || pkg_kintrace_config.c_id_length || ' digits.');
  END IF;

  BEGIN
    SELECT relative_id INTO p_relative_id FROM relative WHERE id_number = p_id_number;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      INSERT INTO relative (full_name, id_number, phone, email)
      VALUES (p_full_name, p_id_number, p_phone, p_email)
      RETURNING relative_id INTO p_relative_id;
  END;

  INSERT INTO deceased_relative (person_id, relative_id, relationship)
  VALUES (p_person_id, p_relative_id, p_relationship);
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    p_relative_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_duplicate, 'This relative is already linked to this deceased person.');
  WHEN e_parent_missing THEN
    p_relative_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_not_found, 'The deceased person does not exist.');
  WHEN e_check_failed THEN
    p_relative_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_bad_value,
                            'A value is not allowed: check the phone (+ and 8-15 digits), e-mail and relationship.');
  WHEN OTHERS THEN
    p_relative_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'sp_add_relative failed: ' || SQLERRM);
END sp_add_relative;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('sp_add_relative') ORDER BY object_type;

SPOOL OFF
