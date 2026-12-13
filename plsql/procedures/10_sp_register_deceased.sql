-- ============================================================================
-- 10_sp_register_deceased.sql - register a deceased person with at least 3 relatives (one transaction)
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
SPOOL screenshots/05_10_sp_register_deceased_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PROCEDURE sp_register_deceased (
  p_full_name   IN  deceased_person.full_name%TYPE,
  p_id_number   IN  deceased_person.id_number%TYPE,
  p_gender      IN  deceased_person.gender%TYPE,
  p_location_id IN  forensic_case.location_id%TYPE,
  p_facility_id IN  forensic_case.facility_id%TYPE,
  p_relatives   IN  pkg_kintrace_config.t_relative_tab,
  p_person_id   OUT deceased_person.person_id%TYPE,
  p_case_id     OUT forensic_case.case_id%TYPE
) IS
  -- Administrator task: register a deceased person, the case (date and time are recorded automatically) and at
  -- least 3 relatives. Everything succeeds or nothing is saved: SAVEPOINT + ROLLBACK TO SAVEPOINT, then ONE COMMIT
  -- at the end because registration is one complete business task.
  e_check_failed EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_failed, -2290);
  e_parent_missing EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_parent_missing, -2291);
  v_rel_id relative.relative_id%TYPE;
  i        PLS_INTEGER;
BEGIN
  SAVEPOINT sp_register;
  p_person_id := NULL;
  p_case_id   := NULL;

  IF fn_is_valid_id(p_id_number) = 'N' THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_invalid_id,
                            'The identification number must be exactly ' || pkg_kintrace_config.c_id_length || ' digits.');
  END IF;
  IF p_relatives.COUNT < pkg_kintrace_config.c_min_relatives THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_few_relatives,
                            'At least ' || pkg_kintrace_config.c_min_relatives || ' relatives are required, but only '
                            || p_relatives.COUNT || ' were given.');
  END IF;

  INSERT INTO deceased_person (full_name, id_number, gender)
  VALUES (p_full_name, p_id_number, p_gender)
  RETURNING person_id INTO p_person_id;

  INSERT INTO forensic_case (person_id, location_id, facility_id, record_capture_date)
  VALUES (p_person_id, p_location_id, p_facility_id, TRUNC(SYSDATE))
  RETURNING case_id INTO p_case_id;

  i := p_relatives.FIRST;
  WHILE i IS NOT NULL LOOP
    sp_add_relative(p_person_id, p_relatives(i).full_name, p_relatives(i).id_number, p_relatives(i).phone,
                    p_relatives(i).relationship, v_rel_id, p_relatives(i).email);
    i := p_relatives.NEXT(i);
  END LOOP;

  COMMIT;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO SAVEPOINT sp_register;
    p_person_id := NULL; p_case_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_duplicate,
                            'A deceased person with this identification number is already registered. Nothing was saved.');
  WHEN e_check_failed OR e_parent_missing THEN
    ROLLBACK TO SAVEPOINT sp_register;
    p_person_id := NULL; p_case_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_bad_value,
                            'A value is not allowed (gender, location, facility or relative data). Nothing was saved.');
  WHEN OTHERS THEN
    ROLLBACK TO SAVEPOINT sp_register;
    p_person_id := NULL; p_case_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;    -- our own clear message: pass it on unchanged
    END IF;
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'Registration failed and was undone: ' || SQLERRM);
END sp_register_deceased;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('sp_register_deceased') ORDER BY object_type;

SPOOL OFF
