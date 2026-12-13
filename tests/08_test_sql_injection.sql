-- ============================================================================
-- 08_test_sql_injection.sql - SQL injection attempts against the real code, and an unsafe demo for contrast
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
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
SPOOL screenshots/06_test_sql_injection_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;


WHENEVER SQLERROR CONTINUE
SET SERVEROUTPUT ON SIZE UNLIMITED

PROMPT ===== 1. Injection through the visitor search (sp_verify_visitor): every attempt must FAIL =====
DECLARE
  v_res VARCHAR2(20); v_name deceased_person.full_name%TYPE; v_loc VARCHAR2(300);
  v_real deceased_person.id_number%TYPE;
BEGIN
  SELECT MIN(id_number) INTO v_real FROM deceased_person WHERE id_number NOT LIKE '88888888888888%';
  sp_verify_visitor('x'' OR ''1''=''1', '1234567890123456', v_res, v_name, v_loc);
  DBMS_OUTPUT.PUT_LINE('Attack 1 (search  x'' OR ''1''=''1)                      -> ' || v_res || '   (expected NOT_FOUND)');
  sp_verify_visitor('x'' UNION SELECT full_name FROM deceased_person --', '1234567890123456', v_res, v_name, v_loc);
  DBMS_OUTPUT.PUT_LINE('Attack 2 (search  UNION SELECT ...)                      -> ' || v_res || '   (expected NOT_FOUND)');
  sp_verify_visitor(v_real, ''' OR ''1''=''1', v_res, v_name, v_loc);
  DBMS_OUTPUT.PUT_LINE('Attack 3 (visitor id  '' OR ''1''=''1, real person)         -> ' || v_res || '   (expected DENIED)');
  sp_verify_visitor(v_real, '1234567890123456'' OR ''1''=''1', v_res, v_name, v_loc);
  DBMS_OUTPUT.PUT_LINE('Attack 4 (visitor id with quote after 16 digits)         -> ' || v_res || '   (expected DENIED)');
  DBMS_OUTPUT.PUT_LINE('Name returned in the last attack: ' || NVL(v_name, '(nothing)'));
END;
/

PROMPT ===== 2. Injection through the auditor search (sp_search_audit), run as kt_auditor =====
DEFINE v_pw_aud = '<your_aud_password>'
CONNECT kt_auditor/"&v_pw_aud"@//localhost:1521/&v_pdb
DECLARE
  c SYS_REFCURSOR; v_n PLS_INTEGER;
  v_id NUMBER; v_u VARCHAR2(128); v_t TIMESTAMP; v_tab VARCHAR2(30); v_op VARCHAR2(10); v_r VARCHAR2(7); v_why VARCHAR2(200); v_rows NUMBER;
  PROCEDURE run_search (p_label VARCHAR2, p_user VARCHAR2, p_result VARCHAR2, p_sort VARCHAR2, p_expect VARCHAR2) IS
  BEGIN
    umwariwase_admin.sp_search_audit(p_user, p_result, p_sort, c);
    v_n := 0;
    LOOP FETCH c INTO v_id, v_u, v_t, v_tab, v_op, v_r, v_why, v_rows; EXIT WHEN c%NOTFOUND; v_n := v_n + 1; END LOOP;
    CLOSE c;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 62) || '-> ' || v_n || ' rows   (expected ' || p_expect || ')');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 62) || '-> ' || SQLERRM);
  END run_search;
BEGIN
  run_search('Normal search for user UMWARIWASE_ADMIN', 'UMWARIWASE_ADMIN', NULL, 'ACTION_TIME', 'some rows (all attempts of the owner)');
  run_search('Attack 5: user = x'' OR ''1''=''1', 'x'' OR ''1''=''1', NULL, 'ACTION_TIME', '0 rows: it is only a value, no user has that name');
  run_search('Attack 6: result = DENIED'' OR ''1''=''1', 'UMWARIWASE_ADMIN', 'DENIED'' OR ''1''=''1', 'ACTION_TIME', '0 rows: no result has that text');
  run_search('Attack 7: sort = ACTION_TIME; DROP TABLE holidays', 'UMWARIWASE_ADMIN', NULL, 'ACTION_TIME; DROP TABLE holidays', 'ORA-20105 invalid sort column');
  run_search('Attack 8: sort = (SELECT password FROM sys.user$)', 'UMWARIWASE_ADMIN', NULL, '(SELECT password FROM sys.user$)', 'ORA-20105 invalid sort column');
  run_search('Attack 9: sort = 1 DESC, 2', 'UMWARIWASE_ADMIN', NULL, '1 DESC, 2', 'ORA-20105 invalid sort column');
END;
/

PROMPT ===== 3. Contrast (demo only): the SAME search written the UNSAFE way, with text joined together =====
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
CREATE OR REPLACE PROCEDURE sp_demo_unsafe_search (p_user IN VARCHAR2, p_rows OUT SYS_REFCURSOR) IS
BEGIN
  -- DEMO ONLY - NEVER DO THIS: the user's text becomes part of the SQL statement.
  OPEN p_rows FOR 'SELECT audit_id FROM audit_log WHERE db_user = ''' || p_user || '''';
END;
/
DECLARE
  c SYS_REFCURSOR; v_id NUMBER; v_unsafe PLS_INTEGER := 0; v_safe PLS_INTEGER := 0; v_total PLS_INTEGER;
BEGIN
  sp_demo_unsafe_search('x'' OR ''1''=''1', c);
  LOOP FETCH c INTO v_id; EXIT WHEN c%NOTFOUND; v_unsafe := v_unsafe + 1; END LOOP; CLOSE c;
  SELECT COUNT(*) INTO v_total FROM audit_log;
  SELECT COUNT(*) INTO v_safe FROM audit_log WHERE db_user = 'x'' OR ''1''=''1';
  DBMS_OUTPUT.PUT_LINE('UNSAFE version with the attack text: ' || v_unsafe || ' rows returned (the whole log: ' || v_total || ')  <-- the attack WORKS');
  DBMS_OUTPUT.PUT_LINE('SAFE version (bind variable), same text: ' || v_safe || ' rows  <-- the attack FAILS');
END;
/
DROP PROCEDURE sp_demo_unsafe_search;
PROMPT == The demo procedure is removed. Proof: nothing unsafe is left in the schema (expected 0) ==
SELECT COUNT(*) AS unsafe_demo_objects_left FROM user_objects WHERE object_name = 'SP_DEMO_UNSAFE_SEARCH';
PROMPT == Proof that the attack on sp_search_audit did not damage anything: holidays still has its rows ==
SELECT COUNT(*) AS holidays_rows FROM holidays;

SPOOL OFF
