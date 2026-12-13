
-- ============================================================================
-- 03_test_procedures.sql - normal, edge and invalid tests of the procedures
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase V)
-- Run with   : SQL Developer, using F5 (Run Script)
-- Connection : kintrace_admin
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 200
SET LINESIZE 220

PROMPT
PROMPT ============================================================
PROMPT PHASE V - TEST 3: PROCEDURE TESTS
PROMPT ============================================================

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

DECLARE
  v_act    VARCHAR2(300);
  v_rels   pkg_kintrace_config.t_relative_tab;
  v_person deceased_person.person_id%TYPE;
  v_case   forensic_case.case_id%TYPE;
  v_rel1   relative.relative_id%TYPE;
  v_rel2   relative.relative_id%TYPE;
  v_loc    location.location_id%TYPE;
  v_fac    facility.facility_id%TYPE;
  v_t1     deceased_person.person_id%TYPE;
  v_t3     deceased_person.person_id%TYPE;
  v_n      PLS_INTEGER;
  v_n2     PLS_INTEGER;
  v_res    VARCHAR2(20);
  v_name   deceased_person.full_name%TYPE;
  v_text   VARCHAR2(300);
  v_dup    deceased_person.full_name%TYPE;

  PROCEDURE add_rel (
    p_idx   PLS_INTEGER,
    p_id    VARCHAR2,
    p_phone VARCHAR2 DEFAULT '+250780009999'
  ) IS
  BEGIN
    v_rels(p_idx).full_name := 'Test Relative ' || p_id;
    v_rels(p_idx).id_number := p_id;
    v_rels(p_idx).phone := p_phone;
    v_rels(p_idx).email := NULL;
    v_rels(p_idx).relationship := 'OTHER';
  END add_rel;

BEGIN
  SELECT MIN(location_id) INTO v_loc FROM location;
  SELECT MIN(facility_id) INTO v_fac FROM facility;

  SELECT person_id
  INTO v_t1
  FROM deceased_person
  WHERE id_number = '8888888888888801';

  SELECT person_id
  INTO v_t3
  FROM deceased_person
  WHERE id_number = '8888888888888803';

  SELECT full_name
  INTO v_dup
  FROM deceased_person
  WHERE id_number NOT LIKE '88888888888888%'
  GROUP BY full_name
  HAVING COUNT(*) > 1
  FETCH FIRST 1 ROW ONLY;

  -- ============================================================
  -- PROCEDURE 1: SP_REGISTER_DECEASED
  -- ============================================================

  -- Normal: exactly three relatives (the minimum).
  add_rel(1,'8888888888888851');
  add_rel(2,'8888888888888852');
  add_rel(3,'8888888888888853');

  sp_register_deceased(
    'Zzyx Registered',
    '8888888888888841',
    'MASCULINO',
    v_loc,
    v_fac,
    v_rels,
    v_person,
    v_case
  );

  SELECT TO_CHAR(
    CASE WHEN v_person IS NOT NULL AND v_case IS NOT NULL
         THEN 1 ELSE 0 END
  )
  INTO v_act
  FROM dual;

  sp_test_record(
    'sp_register_deceased', 'NORMAL',
    '3 relatives (the minimum): person_id returned',
    '1', v_act
  );

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM deceased_relative
  WHERE person_id = v_person;

  sp_test_record(
    'sp_register_deceased', 'NORMAL',
    '3 relatives linked', '3', v_act
  );

  SELECT claim_status
  INTO v_act
  FROM forensic_case
  WHERE case_id = v_case;

  sp_test_record(
    'sp_register_deceased', 'NORMAL',
    'new case starts UNCLAIMED', 'UNCLAIMED', v_act
  );

  -- Edge: four relatives.
  v_rels.DELETE;

  add_rel(1,'8888888888888854');
  add_rel(2,'8888888888888855');
  add_rel(3,'8888888888888856');
  add_rel(4,'8888888888888857');

  sp_register_deceased(
    'Zzyx Registered Four',
    '8888888888888842',
    'FEMENINO',
    v_loc,
    v_fac,
    v_rels,
    v_person,
    v_case
  );

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM deceased_relative
  WHERE person_id = v_person;

  sp_test_record(
    'sp_register_deceased', 'EDGE',
    '4 relatives (more than the minimum)', '4', v_act
  );

  -- Invalid: only two relatives.
  v_rels.DELETE;

  add_rel(1,'8888888888888861');
  add_rel(2,'8888888888888862');

  SELECT COUNT(*)
  INTO v_n
  FROM deceased_person
  WHERE id_number LIKE '88888888888888%';

  BEGIN
    sp_register_deceased(
      'Zzyx Two',
      '8888888888888843',
      'MASCULINO',
      v_loc,
      v_fac,
      v_rels,
      v_person,
      v_case
    );

    sp_test_record(
      'sp_register_deceased', 'INVALID',
      'only 2 relatives', '-20005', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_register_deceased', 'INVALID',
        'only 2 relatives', '-20005', TO_CHAR(SQLCODE)
      );
  END;

  SELECT COUNT(*)
  INTO v_n2
  FROM deceased_person
  WHERE id_number LIKE '88888888888888%';

  SELECT CASE WHEN v_n2 = v_n THEN 'unchanged' ELSE 'changed' END
  INTO v_act
  FROM dual;

  sp_test_record(
    'sp_register_deceased', 'INVALID',
    'after refusal nothing was saved (person count unchanged)',
    'unchanged', v_act
  );

  -- Invalid: identification number is not 16 digits.
  v_rels.DELETE;

  add_rel(1,'8888888888888863');
  add_rel(2,'8888888888888864');
  add_rel(3,'8888888888888865');

  BEGIN
    sp_register_deceased(
      'Zzyx Badid',
      '123',
      'MASCULINO',
      v_loc,
      v_fac,
      v_rels,
      v_person,
      v_case
    );

    sp_test_record(
      'sp_register_deceased', 'INVALID',
      'identification number is not 16 digits',
      '-20001', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_register_deceased', 'INVALID',
        'identification number is not 16 digits',
        '-20001', TO_CHAR(SQLCODE)
      );
  END;

  -- Invalid: duplicate identification number.
  BEGIN
    sp_register_deceased(
      'Zzyx Again',
      '8888888888888841',
      'MASCULINO',
      v_loc,
      v_fac,
      v_rels,
      v_person,
      v_case
    );

    sp_test_record(
      'sp_register_deceased', 'INVALID',
      'identification number already registered',
      '-20002', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_register_deceased', 'INVALID',
        'identification number already registered',
        '-20002', TO_CHAR(SQLCODE)
      );
  END;

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM relative
  WHERE id_number = '8888888888888863';

  sp_test_record(
    'sp_register_deceased', 'INVALID',
    'duplicate refused: its new relative was rolled back too (0 rows)',
    '0', v_act
  );

  -- Invalid: gender not allowed.
  BEGIN
    sp_register_deceased(
      'Zzyx Badgender',
      '8888888888888844',
      'UNKNOWN',
      v_loc,
      v_fac,
      v_rels,
      v_person,
      v_case
    );

    sp_test_record(
      'sp_register_deceased', 'INVALID',
      'gender not allowed', '-20007', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_register_deceased', 'INVALID',
        'gender not allowed', '-20007', TO_CHAR(SQLCODE)
      );
  END;

  -- Failure part-way: third relative has an invalid phone.
  v_rels.DELETE;

  add_rel(1,'8888888888888871');
  add_rel(2,'8888888888888872');
  add_rel(3,'8888888888888873','abc');

  BEGIN
    sp_register_deceased(
      'Zzyx Partway',
      '8888888888888845',
      'MASCULINO',
      v_loc,
      v_fac,
      v_rels,
      v_person,
      v_case
    );

    sp_test_record(
      'sp_register_deceased', 'INVALID',
      'third relative has an invalid phone (failure part-way)',
      '-20007', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_register_deceased', 'INVALID',
        'third relative has an invalid phone (failure part-way)',
        '-20007', TO_CHAR(SQLCODE)
      );
  END;

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM deceased_person
  WHERE id_number = '8888888888888845';

  sp_test_record(
    'sp_register_deceased', 'INVALID',
    'part-way failure: person NOT saved (rollback to savepoint)',
    '0', v_act
  );

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM relative
  WHERE id_number IN (
    '8888888888888871',
    '8888888888888872'
  );

  sp_test_record(
    'sp_register_deceased', 'INVALID',
    'part-way failure: first two relatives NOT saved',
    '0', v_act
  );

  -- ============================================================
  -- PROCEDURE 2: SP_ADD_RELATIVE
  -- ============================================================

  sp_add_relative(
    v_t1,
    'Test Relative Fourth',
    '8888888888888814',
    '+250780000014',
    'CHILD',
    v_rel1
  );

  COMMIT;

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM deceased_relative
  WHERE person_id = v_t1;

  sp_test_record(
    'sp_add_relative', 'NORMAL',
    'new relative added to T1 (T1 now has 4)',
    '4', v_act
  );

  -- Reuse the same relative for a second deceased person.
  sp_add_relative(
    v_t3,
    'Test Relative Fourth',
    '8888888888888814',
    '+250780000014',
    'CHILD',
    v_rel2
  );

  COMMIT;

  SELECT TO_CHAR(
    CASE WHEN v_rel1 = v_rel2 THEN 1 ELSE 0 END
  )
  INTO v_act
  FROM dual;

  sp_test_record(
    'sp_add_relative', 'EDGE',
    'same relative linked to a second deceased person is re-used (same relative_id)',
    '1', v_act
  );

  SELECT TO_CHAR(COUNT(*))
  INTO v_act
  FROM relative
  WHERE id_number = '8888888888888814';

  sp_test_record(
    'sp_add_relative', 'EDGE',
    're-used relative: still one row in RELATIVE',
    '1', v_act
  );

  -- Invalid: relative already linked to T1.
  BEGIN
    sp_add_relative(
      v_t1,
      'Test Relative Fourth',
      '8888888888888814',
      '+250780000014',
      'CHILD',
      v_rel1
    );

    sp_test_record(
      'sp_add_relative', 'INVALID',
      'relative already linked to this person',
      '-20002', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_add_relative', 'INVALID',
        'relative already linked to this person',
        '-20002', TO_CHAR(SQLCODE)
      );
  END;

  -- Invalid: identification number format.
  BEGIN
    sp_add_relative(
      v_t1,
      'Bad Id',
      '123',
      '+250780000015',
      'CHILD',
      v_rel1
    );

    sp_test_record(
      'sp_add_relative', 'INVALID',
      'identification number is not 16 digits',
      '-20001', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_add_relative', 'INVALID',
        'identification number is not 16 digits',
        '-20001', TO_CHAR(SQLCODE)
      );
  END;

  -- Invalid: phone number format.
  BEGIN
    sp_add_relative(
      v_t1,
      'Bad Phone',
      '8888888888888815',
      '0780000015',
      'CHILD',
      v_rel1
    );

    sp_test_record(
      'sp_add_relative', 'INVALID',
      'phone number is not in international format',
      '-20007', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_add_relative', 'INVALID',
        'phone number is not in international format',
        '-20007', TO_CHAR(SQLCODE)
      );
  END;

  ROLLBACK;

  -- Invalid: deceased person does not exist.
  BEGIN
    sp_add_relative(
      -1,
      'No Person',
      '8888888888888816',
      '+250780000016',
      'CHILD',
      v_rel1
    );

    sp_test_record(
      'sp_add_relative', 'INVALID',
      'deceased person does not exist',
      '-20003', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_add_relative', 'INVALID',
        'deceased person does not exist',
        '-20003', TO_CHAR(SQLCODE)
      );
  END;

  ROLLBACK;

  -- ============================================================
  -- PROCEDURE 3: SP_VERIFY_VISITOR
  -- ============================================================

  sp_verify_visitor(
    'Zzyx Testfirst',
    '8888888888888811',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'NORMAL',
    'registered relative: access GRANTED',
    'GRANTED', v_act
  );

  SELECT v_name INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'NORMAL',
    'GRANTED shows the name',
    'Zzyx Testfirst', v_act
  );

  SELECT CASE WHEN v_text IS NOT NULL THEN '1' ELSE '0' END
  INTO v_act
  FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'NORMAL',
    'GRANTED shows the hospital or mortuary',
    '1', v_act
  );

  sp_verify_visitor(
    '8888888888888801',
    '8888888888888812',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'NORMAL',
    'search by identification number, another relative: GRANTED',
    'GRANTED', v_act
  );

  sp_verify_visitor(
    '  zzyx testfirst ',
    ' 8888888888888811 ',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'EDGE',
    'spaces and lower case in both inputs: GRANTED',
    'GRANTED', v_act
  );

  sp_verify_visitor(
    'Zzyx Testfirst',
    '8888888888888821',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'INVALID',
    'visitor is not a relative of this person: DENIED',
    'DENIED', v_act
  );

  SELECT NVL(v_name, '(null)')
  INTO v_act
  FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'INVALID',
    'DENIED shows no information',
    '(null)', v_act
  );

  sp_verify_visitor(
    'Zzyx Testfirst',
    'abc',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'INVALID',
    'visitor number badly formed: DENIED',
    'DENIED', v_act
  );

  sp_verify_visitor(
    'Nobody Atall',
    '8888888888888811',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'INVALID',
    'unknown name: NOT_FOUND',
    'NOT_FOUND', v_act
  );

  sp_verify_visitor(
    v_dup,
    '8888888888888811',
    v_res,
    v_name,
    v_text
  );

  SELECT v_res INTO v_act FROM dual;

  sp_test_record(
    'sp_verify_visitor', 'INVALID',
    'name shared by several persons: AMBIGUOUS',
    'AMBIGUOUS', v_act
  );

  -- Invalid: empty search text.
  BEGIN
    sp_verify_visitor(
      '',
      '8888888888888811',
      v_res,
      v_name,
      v_text
    );

    sp_test_record(
      'sp_verify_visitor', 'INVALID',
      'empty search text',
      '-20007', 'no error'
    );
  EXCEPTION
    WHEN OTHERS THEN
      sp_test_record(
        'sp_verify_visitor', 'INVALID',
        'empty search text',
        '-20007', TO_CHAR(SQLCODE)
      );
  END;

END;
/

PROMPT
PROMPT ============================================================
PROMPT PROCEDURE TEST RESULTS
PROMPT ============================================================

SELECT test_no,
       subprogram,
       category,
       scenario,
       expected,
       actual,
       result,
       tested_at
FROM test_log
WHERE subprogram IN (
  'sp_register_deceased',
  'sp_add_relative',
  'sp_verify_visitor'
)
ORDER BY test_no;

PROMPT
PROMPT PROCEDURE TEST SUMMARY
PROMPT ============================================================

SELECT result, COUNT(*) AS total_tests
FROM test_log
WHERE subprogram IN (
  'sp_register_deceased',
  'sp_add_relative',
  'sp_verify_visitor'
)
GROUP BY result
ORDER BY result;

PROMPT
PROMPT PHASE V PROCEDURE TESTS FINISHED.

SET FEEDBACK ON
SET LINESIZE 180

PROMPT == Environment ==

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT == Test log totals ==

SELECT result, COUNT(*) AS total_tests
FROM test_log
GROUP BY result
ORDER BY result;

PROMPT == Test records and relative counts ==

SELECT d.id_number,
       d.full_name,
       f.claim_status,
       (SELECT COUNT(*)
        FROM deceased_relative dr
        WHERE dr.person_id = d.person_id) AS relative_count
FROM deceased_person d
LEFT JOIN forensic_case f
       ON f.person_id = d.person_id
WHERE d.id_number IN (
    '8888888888888801',
    '8888888888888802',
    '8888888888888803',
    '8888888888888804'
)
ORDER BY d.id_number;

PROMPT == Notifications for temporary test cases ==

SELECT d.id_number,
       n.status,
       COUNT(*) AS notification_count
FROM deceased_person d
JOIN forensic_case f
     ON f.person_id = d.person_id
JOIN notification n
     ON n.case_id = f.case_id
WHERE d.id_number LIKE '88888888888888%'
GROUP BY d.id_number, n.status
ORDER BY d.id_number, n.status;

PROMPT == Confirm database connection ==

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

PROMPT == Test log totals ==

SELECT result, COUNT(*) AS total_tests
FROM test_log
GROUP BY result
ORDER BY result;

PROMPT == Check all four setup records ==

SELECT id_number, full_name
FROM deceased_person
WHERE id_number BETWEEN
      '8888888888888801' AND '8888888888888804'
ORDER BY id_number;

PROMPT == Check notification table ==

SELECT COUNT(*) AS total_notifications
FROM notification;
