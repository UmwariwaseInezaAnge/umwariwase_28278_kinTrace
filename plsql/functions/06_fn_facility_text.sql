-- ============================================================================
-- 06_fn_facility_text.sql - LOOK UP the hospital or mortuary of a person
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
SPOOL screenshots/05_06_fn_facility_text_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_facility_text (p_person_id IN deceased_person.person_id%TYPE) RETURN VARCHAR2 IS
  -- Text shown to a verified visitor, e.g. 'CHUK Mortuary (mortuary), Kigali'. Latest case of the person.
  -- Called by: sp_verify_visitor.
  v_text VARCHAR2(300);
BEGIN
  SELECT fa.facility_name || ' (' || LOWER(fa.facility_type) || '), ' || fa.city
  INTO   v_text
  FROM   forensic_case fc
  JOIN   facility fa ON fa.facility_id = fc.facility_id
  WHERE  fc.person_id = p_person_id
  ORDER  BY fc.registered_at DESC
  FETCH  FIRST 1 ROW ONLY;
  RETURN v_text;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_not_found, 'No case or facility found for person ' || p_person_id || '.');
END fn_facility_text;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('fn_facility_text') ORDER BY object_type;

SPOOL OFF
