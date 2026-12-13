-- ============================================================================
-- 02_test_functions.sql - normal, edge and invalid tests of the 5 functions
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
SPOOL screenshots/05_test_02_functions_output.txt
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

DECLARE
  v_act VARCHAR2(300);
  v_id  deceased_person.person_id%TYPE;
  v_t1  deceased_person.person_id%TYPE;
  v_t2  deceased_person.person_id%TYPE;
  v_c1  forensic_case.case_id%TYPE;
  v_c3  forensic_case.case_id%TYPE;
  v_dup deceased_person.full_name%TYPE;
  v_txt VARCHAR2(300);
  v_h   NUMBER;
BEGIN
  SELECT person_id INTO v_t1 FROM deceased_person WHERE id_number = '8888888888888801';
  SELECT person_id INTO v_t2 FROM deceased_person WHERE id_number = '8888888888888802';
  SELECT case_id INTO v_c1 FROM forensic_case WHERE person_id = v_t1;
  SELECT case_id INTO v_c3 FROM forensic_case WHERE person_id = (SELECT person_id FROM deceased_person WHERE id_number = '8888888888888803');
  SELECT full_name INTO v_dup FROM deceased_person WHERE id_number NOT LIKE '88888888888888%' GROUP BY full_name HAVING COUNT(*) > 1 FETCH FIRST 1 ROW ONLY;
  SELECT TO_CHAR(fn_is_valid_id('1234567890123456')) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'NORMAL', '16 digits', 'Y', v_act);
  SELECT TO_CHAR(fn_is_valid_id('123456789012345')) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'EDGE', '15 digits (one too short)', 'N', v_act);
  SELECT TO_CHAR(fn_is_valid_id('12345678901234567')) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'EDGE', '17 digits (one too long)', 'N', v_act);
  SELECT TO_CHAR(fn_is_valid_id('ABCDEFGHIJKLMNOP')) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'INVALID', 'letters instead of digits', 'N', v_act);
  SELECT TO_CHAR(fn_is_valid_id(NULL)) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'INVALID', 'NULL', 'N', v_act);
  SELECT TO_CHAR(fn_is_valid_id('123456 890123456')) INTO v_act FROM dual;
  sp_test_record('fn_is_valid_id', 'INVALID', '16 characters with a space', 'N', v_act);
  SELECT TO_CHAR(CASE WHEN fn_find_person('zzyx TESTFIRST') = v_t1 THEN 'same person_id as T1' END) INTO v_act FROM dual;
  sp_test_record('fn_find_person', 'NORMAL', 'find by name (any letter case)', 'same person_id as T1', v_act);
  SELECT TO_CHAR(CASE WHEN fn_find_person('8888888888888801') = v_t1 THEN 'same person_id as T1' END) INTO v_act FROM dual;
  sp_test_record('fn_find_person', 'NORMAL', 'find by 16-digit identification number', 'same person_id as T1', v_act);
  SELECT TO_CHAR(CASE WHEN fn_find_person('   Zzyx Testfirst  ') = v_t1 THEN 'same person_id as T1' END) INTO v_act FROM dual;
  sp_test_record('fn_find_person', 'EDGE', 'name with spaces before and after', 'same person_id as T1', v_act);
  BEGIN
    v_id := fn_find_person('Nobody Atall');
    sp_test_record('fn_find_person', 'INVALID', 'name that does not exist', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_find_person', 'INVALID', 'name that does not exist', '-20003', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_id := fn_find_person('7777777777777777');
    sp_test_record('fn_find_person', 'INVALID', 'unknown identification number', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_find_person', 'INVALID', 'unknown identification number', '-20003', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_id := fn_find_person(v_dup);
    sp_test_record('fn_find_person', 'INVALID', 'name shared by several persons', '-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_find_person', 'INVALID', 'name shared by several persons', '-20004', TO_CHAR(SQLCODE));
  END;
  BEGIN
    v_id := fn_find_person('   ');
    sp_test_record('fn_find_person', 'INVALID', 'empty search text', '-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_find_person', 'INVALID', 'empty search text', '-20007', TO_CHAR(SQLCODE));
  END;
  SELECT TO_CHAR(fn_is_relative_verified(v_t1, '8888888888888811')) INTO v_act FROM dual;
  sp_test_record('fn_is_relative_verified', 'NORMAL', 'visitor is a registered relative of T1', 'Y', v_act);
  SELECT TO_CHAR(fn_is_relative_verified(v_t1, '8888888888888821')) INTO v_act FROM dual;
  sp_test_record('fn_is_relative_verified', 'NORMAL', 'visitor is a relative of another person (T2), not of T1', 'N', v_act);
  SELECT TO_CHAR(fn_is_relative_verified(v_t1, ' 8888888888888812 ')) INTO v_act FROM dual;
  sp_test_record('fn_is_relative_verified', 'EDGE', 'registered relative with spaces around the number', 'Y', v_act);
  SELECT TO_CHAR(fn_is_relative_verified(v_t1, '123')) INTO v_act FROM dual;
  sp_test_record('fn_is_relative_verified', 'INVALID', 'visitor number is not 16 digits', 'N', v_act);
  SELECT TO_CHAR(fn_is_relative_verified(v_t1, NULL)) INTO v_act FROM dual;
  sp_test_record('fn_is_relative_verified', 'INVALID', 'visitor number is NULL', 'N', v_act);
  SELECT TO_CHAR(ROUND(fn_hours_unclaimed(v_c1))) INTO v_act FROM dual;
  sp_test_record('fn_hours_unclaimed', 'NORMAL', 'case registered 30 hours ago', '30', v_act);
  SELECT TO_CHAR(NVL(TO_CHAR(fn_hours_unclaimed(v_c3)), '(null)')) INTO v_act FROM dual;
  sp_test_record('fn_hours_unclaimed', 'EDGE', 'case already claimed returns NULL', '(null)', v_act);
  BEGIN
    v_h := fn_hours_unclaimed(-1);
    sp_test_record('fn_hours_unclaimed', 'INVALID', 'case that does not exist', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_hours_unclaimed', 'INVALID', 'case that does not exist', '-20003', TO_CHAR(SQLCODE));
  END;
  SELECT TO_CHAR(CASE WHEN fn_facility_text(v_t1) LIKE '%(%), %' THEN 1 ELSE 0 END) INTO v_act FROM dual;
  sp_test_record('fn_facility_text', 'NORMAL', 'facility text contains a comma and the city', '1', v_act);
  BEGIN
    v_txt := fn_facility_text(-1);
    sp_test_record('fn_facility_text', 'INVALID', 'person without a case', '-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN
    sp_test_record('fn_facility_text', 'INVALID', 'person without a case', '-20003', TO_CHAR(SQLCODE));
  END;
END;
/

SPOOL OFF
