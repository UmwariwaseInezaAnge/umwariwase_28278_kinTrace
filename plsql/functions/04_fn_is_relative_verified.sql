-- ============================================================================
-- 04_fn_is_relative_verified.sql - VALIDATE a visitor against the registered relatives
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
SPOOL screenshots/05_04_fn_is_relative_verified_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_is_relative_verified (
  p_person_id  IN deceased_person.person_id%TYPE,
  p_visitor_id IN VARCHAR2
) RETURN VARCHAR2 IS
  -- Visitor search steps 4-5: 'Y' when the visitor's identification number is one of the registered relatives
  -- of this deceased person. A badly formed number is simply not verified. Called by: sp_verify_visitor.
  v_count PLS_INTEGER;
BEGIN
  IF fn_is_valid_id(TRIM(p_visitor_id)) = 'N' THEN
    RETURN 'N';
  END IF;
  SELECT COUNT(*) INTO v_count
  FROM   deceased_relative dr
  JOIN   relative r ON r.relative_id = dr.relative_id
  WHERE  dr.person_id = p_person_id
  AND    r.id_number  = TRIM(p_visitor_id);
  RETURN CASE WHEN v_count > 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'fn_is_relative_verified failed: ' || SQLERRM);
END fn_is_relative_verified;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('fn_is_relative_verified') ORDER BY object_type;

SPOOL OFF
