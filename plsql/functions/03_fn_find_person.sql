-- ============================================================================
-- 03_fn_find_person.sql - LOOK UP a deceased person by name or identification number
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
SPOOL screenshots/05_03_fn_find_person_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_find_person (p_search IN VARCHAR2) RETURN deceased_person.person_id%TYPE IS
  -- Visitor search step 1-2: a 16-digit text is treated as an identification number, anything else as a full name
  -- (not case sensitive). Called by: sp_verify_visitor.
  v_search VARCHAR2(200) := TRIM(p_search);
  v_id     deceased_person.person_id%TYPE;
BEGIN
  IF v_search IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_bad_value, 'Please enter a full name or an identification number.');
  END IF;

  IF fn_is_valid_id(v_search) = 'Y' THEN
    SELECT person_id INTO v_id FROM deceased_person WHERE id_number = v_search;
  ELSE
    SELECT person_id INTO v_id FROM deceased_person WHERE UPPER(full_name) = UPPER(v_search);
  END IF;
  RETURN v_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_not_found, 'No deceased person was found for: ' || p_search);
  WHEN TOO_MANY_ROWS THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_ambiguous,
                            'Several persons have this name. Please search with the identification number.');
END fn_find_person;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('fn_find_person') ORDER BY object_type;

SPOOL OFF
