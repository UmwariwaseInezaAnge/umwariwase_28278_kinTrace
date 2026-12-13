-- ============================================================================
-- 02_fn_is_valid_id.sql - VALIDATE an identification number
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
SPOOL screenshots/05_02_fn_is_valid_id_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE FUNCTION fn_is_valid_id (p_id IN VARCHAR2) RETURN VARCHAR2 IS
  -- Returns 'Y' when p_id is exactly 16 digits, otherwise 'N'.
  -- Called by: sp_register_deceased, sp_add_relative, fn_find_person, fn_is_relative_verified.
BEGIN
  IF p_id IS NULL THEN
    RETURN 'N';
  END IF;
  -- TRANSLATE removes every digit; nothing left (NULL) means the text contained only digits.
  IF LENGTH(p_id) = pkg_kintrace_config.c_id_length AND TRANSLATE(p_id, 'x0123456789', 'x') IS NULL THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(pkg_kintrace_config.c_err_unexpected, 'fn_is_valid_id failed: ' || SQLERRM);
END fn_is_valid_id;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('fn_is_valid_id') ORDER BY object_type;

SPOOL OFF
