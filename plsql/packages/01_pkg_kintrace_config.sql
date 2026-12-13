-- ============================================================================
-- 01_pkg_kintrace_config.sql - constants, error codes and record types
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
SPOOL screenshots/05_01_pkg_config_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

CREATE OR REPLACE PACKAGE pkg_kintrace_config AS
  -- Business rules that may change are kept here, in ONE place, and never typed inside the code.
  c_min_relatives       CONSTANT PLS_INTEGER := 3;    -- at least 3 relatives per deceased person
  c_notify_after_hours  CONSTANT PLS_INTEGER := 24;   -- notify relatives when unclaimed after 24 hours
  c_id_length           CONSTANT PLS_INTEGER := 16;   -- length of an identification number
  c_batch_size          CONSTANT PLS_INTEGER := 500;  -- rows fetched at a time by the bulk process

  c_status_unclaimed    CONSTANT VARCHAR2(10) := 'UNCLAIMED';
  c_status_claimed      CONSTANT VARCHAR2(10) := 'CLAIMED';
  c_notif_pending       CONSTANT VARCHAR2(10) := 'PENDING';
  c_notif_sent          CONSTANT VARCHAR2(10) := 'SENT';
  c_notif_cancelled     CONSTANT VARCHAR2(10) := 'CANCELLED';

  -- User-defined error numbers (range -20000 to -20999)
  c_err_invalid_id      CONSTANT PLS_INTEGER := -20001;  -- identification number is not 16 digits
  c_err_duplicate       CONSTANT PLS_INTEGER := -20002;  -- the value already exists
  c_err_not_found       CONSTANT PLS_INTEGER := -20003;  -- no such person, relative or case
  c_err_ambiguous       CONSTANT PLS_INTEGER := -20004;  -- the name matches several persons
  c_err_few_relatives   CONSTANT PLS_INTEGER := -20005;  -- fewer than the required relatives
  c_err_already_claimed CONSTANT PLS_INTEGER := -20006;  -- the body was already claimed
  c_err_bad_value       CONSTANT PLS_INTEGER := -20007;  -- a value breaks a business rule
  c_err_unexpected      CONSTANT PLS_INTEGER := -20008;  -- any other Oracle error, wrapped

  -- A relative as typed by the administrator when a deceased person is registered.
  TYPE t_relative_rec IS RECORD (
    full_name    relative.full_name%TYPE,
    id_number    relative.id_number%TYPE,
    phone        relative.phone%TYPE,
    email        relative.email%TYPE,
    relationship deceased_relative.relationship%TYPE);
  TYPE t_relative_tab IS TABLE OF t_relative_rec INDEX BY PLS_INTEGER;
END pkg_kintrace_config;
/
SHOW ERRORS
SELECT object_name, object_type, status FROM user_objects WHERE object_name = UPPER('pkg_kintrace_config') ORDER BY object_type;

SPOOL OFF
