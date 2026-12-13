-- ============================================================================
-- 07_load_tables.sql - Task 9: load the tables, parents first
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase IV)
-- Run with   : SQL*Plus from the repository root folder (spool files go to screenshots/)
-- ============================================================================

-- ---- Settings (same as Phase III) -------------------------------------------
DEFINE v_group = i
DEFINE v_sid   = 28278
DEFINE v_fname = umwariwase
DEFINE v_proj  = kintrace
DEFINE v_pdb   = '&v_group._&v_sid._&v_fname._&v_proj._db'
DEFINE v_user  = '&v_fname._admin'
DEFINE v_pwd   = '<your_password>'
-- -----------------------------------------------------------------------------
SET ECHO ON FEEDBACK ON VERIFY OFF LINESIZE 220 PAGESIZE 200 TRIMSPOOL ON SERVEROUTPUT ON SIZE UNLIMITED
CONNECT &v_user./&v_pwd.@//localhost:1521/&v_pdb
SPOOL screenshots/04_07_load_tables_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 9. Insert from the cleaned staging table into the real tables, PARENT TABLES FIRST.
--
-- REAL data (from the Mexico dataset): state, place, gender, birth year, age, height, physical description,
--   admission year, capture date, marks and belongings.
-- DEMO data (generated here, because the dataset has none): facility, deceased full_name, deceased id_number,
--   relatives (names, id numbers, phones, e-mails) and the facility of each case. The generation uses only the
--   row number, so the result is the same every time. Demo id numbers start with 9 and phones with +25078 so they
--   cannot be mistaken for real people. KinTrace does not connect to NIDA: the administrator types this data.

DEFINE v_male   = 'Jean,Eric,Patrick,Claude,Olivier,Emmanuel,Samuel,Didier,Innocent,Theophile,Fabrice,Alexis'
DEFINE v_female = 'Marie,Aline,Grace,Claudine,Josiane,Divine,Esperance,Solange,Beatrice,Jeanne,Vestine,Diane'
DEFINE v_last   = 'Uwimana,Habimana,Mukamana,Niyonsenga,Nsengiyumva,Uwase,Ndayisaba,Mugisha,Iradukunda,Hakizimana,Tuyishime,Ishimwe,Niyonzima,Bizimana,Nkurunziza,Mukeshimana,Uwizeye,Kamanzi,Munyaneza,Twagirimana,Nshimiyimana,Uwera,Ntakirutimana,Murekatete'

PROMPT == 1. FACILITY (demo) ==
INSERT INTO facility (facility_name, facility_type, city) VALUES ('CHUK Mortuary',            'MORTUARY', 'Kigali');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('King Faisal Hospital',     'HOSPITAL', 'Kigali');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('Rwanda Military Hospital', 'HOSPITAL', 'Kigali');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('Kibagabaga Hospital',      'HOSPITAL', 'Kigali');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('Muhima Hospital Mortuary', 'MORTUARY', 'Kigali');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('CHUB Hospital',            'HOSPITAL', 'Huye');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('Ruhengeri Referral Hospital','HOSPITAL','Musanze');
INSERT INTO facility (facility_name, facility_type, city) VALUES ('Rubavu District Hospital', 'HOSPITAL', 'Rubavu');

PROMPT == 2. STATE (found, birth and electoral states) ==
INSERT INTO state (state_name)
SELECT state_name FROM (
  SELECT found_state     AS state_name FROM stg_deceased_clean
  UNION SELECT birth_state     FROM stg_deceased_clean
  UNION SELECT electoral_state FROM stg_deceased_clean)
WHERE  state_name IS NOT NULL
ORDER  BY state_name;

PROMPT == 3. LOCATION (distinct state + municipality where bodies were found) ==
INSERT INTO location (state_id, municipality_or_zone)
SELECT DISTINCT s.state_id, c.found_municipality
FROM   stg_deceased_clean c JOIN state s ON s.state_name = c.found_state;

PROMPT == 4. DECEASED_PERSON ==
INSERT INTO deceased_person (full_name, id_number, gender, birth_year, age_min, age_max,
                             birth_state_id, electoral_state_id, complexion, height_m, hair, skin, teeth, facial_hair, eyes)
SELECT REGEXP_SUBSTR(CASE WHEN c.gender LIKE 'FEMENINO%' THEN '&v_female' ELSE '&v_male' END, '[^,]+', 1, MOD(c.seq, 12) + 1)
       || ' ' || REGEXP_SUBSTR('&v_last', '[^,]+', 1, MOD(c.seq * 7, 24) + 1),
       '9' || LPAD(c.seq * 10, 15, '0'),
       c.gender, c.birth_year_n, c.age_min, c.age_max, sb.state_id, se.state_id,
       c.complexion, c.height_m, c.hair, c.skin, c.teeth, c.facial_hair, c.eyes
FROM   stg_deceased_clean c
LEFT   JOIN state sb ON sb.state_name = c.birth_state
LEFT   JOIN state se ON se.state_name = c.electoral_state
ORDER  BY c.seq;

PROMPT == 5. RELATIVE (demo): 3 relatives per deceased person, 4 when seq is a multiple of 5 ==
-- When seq is a multiple of 40, the third relative is NOT created: that person is linked to the first
-- relative of the previous person instead (a relative with two deceased family members).
INSERT INTO relative (full_name, id_number, phone, email)
SELECT REGEXP_SUBSTR('&v_male,&v_female', '[^,]+', 1, MOD(c.seq * 3 + k.k, 24) + 1) || ' '
       || REGEXP_SUBSTR('&v_last', '[^,]+', 1, MOD(c.seq * 5 + k.k * 11, 24) + 1),
       '9' || LPAD(c.seq * 10 + k.k, 15, '0'),
       '+25078' || LPAD(MOD(c.seq * 7919 + k.k * 104729, 10000000), 7, '0'),
       CASE WHEN MOD(c.seq + k.k, 2) = 0
            THEN LOWER(REGEXP_SUBSTR('&v_male,&v_female', '[^,]+', 1, MOD(c.seq * 3 + k.k, 24) + 1)) || '.' || c.seq || '.' || k.k || '@demo.example' END
FROM   stg_deceased_clean c
CROSS  JOIN (SELECT LEVEL AS k FROM dual CONNECT BY LEVEL <= 4) k
WHERE  (k.k <= 3 OR MOD(c.seq, 5) = 0)
AND    NOT (k.k = 3 AND MOD(c.seq, 40) = 0 AND c.seq > 1)
ORDER  BY c.seq, k.k;

PROMPT == 6. FORENSIC_CASE ==
INSERT INTO forensic_case (person_id, location_id, facility_id, admission_year, admission_identity,
                           record_capture_date, registered_at, claim_status)
SELECT p.person_id, l.location_id, f.facility_id, c.admission_year_n,
       CASE c.admission_name WHEN 'PFSI' THEN 'UNIDENTIFIED_AT_ADMISSION' WHEN 'ANONIMIZADO' THEN 'NAME_SUPPRESSED' END,
       c.capture_dt, CAST(c.capture_dt AS TIMESTAMP), 'UNCLAIMED'
FROM   stg_deceased_clean c
JOIN   deceased_person p ON p.id_number = '9' || LPAD(c.seq * 10, 15, '0')
JOIN   state s           ON s.state_name = c.found_state
JOIN   location l        ON l.state_id = s.state_id
                        AND (l.municipality_or_zone = c.found_municipality OR (l.municipality_or_zone IS NULL AND c.found_municipality IS NULL))
JOIN   (SELECT facility_id, ROW_NUMBER() OVER (ORDER BY facility_id) - 1 AS rn FROM facility) f ON f.rn = MOD(c.seq, 8)
ORDER  BY c.seq;

PROMPT == 7. DECEASED_RELATIVE (junction) ==
INSERT INTO deceased_relative (person_id, relative_id, relationship)
SELECT p.person_id, r.relative_id, DECODE(k.k, 1, 'PARENT', 2, 'SPOUSE', 3, 'SIBLING', 'CHILD')
FROM   stg_deceased_clean c
CROSS  JOIN (SELECT LEVEL AS k FROM dual CONNECT BY LEVEL <= 4) k
JOIN   deceased_person p ON p.id_number = '9' || LPAD(c.seq * 10, 15, '0')
JOIN   relative r ON r.id_number = '9' || LPAD(CASE WHEN k.k = 3 AND MOD(c.seq, 40) = 0 AND c.seq > 1
                                                    THEN (c.seq - 1) * 10 + 1 ELSE c.seq * 10 + k.k END, 15, '0')
WHERE  (k.k <= 3 OR MOD(c.seq, 5) = 0);

PROMPT == 8. IDENTIFYING_MARK (one row for every mark recorded in the source) ==
INSERT INTO identifying_mark (person_id, mark_type, description)
SELECT p.person_id, m.mark_type, CASE WHEN m.txt = 'ANONIMIZADO' THEN NULL ELSE m.txt END
FROM  (SELECT seq, 'SIGN' AS mark_type, particular_signs AS txt FROM stg_deceased_clean WHERE particular_signs IS NOT NULL
       UNION ALL SELECT seq, 'SCAR',   scars   FROM stg_deceased_clean WHERE scars   IS NOT NULL
       UNION ALL SELECT seq, 'TATTOO', tattoos FROM stg_deceased_clean WHERE tattoos IS NOT NULL) m
JOIN   deceased_person p ON p.id_number = '9' || LPAD(m.seq * 10, 15, '0')
ORDER  BY m.seq, m.mark_type;

PROMPT == 9. BELONGING (one row for every item recorded in the source) ==
INSERT INTO belonging (case_id, belonging_type, description)
SELECT fc.case_id, b.belonging_type, CASE WHEN b.txt = 'ANONIMIZADO' THEN NULL ELSE b.txt END
FROM  (SELECT seq, 'CLOTHING_OR_ACCESSORY' AS belonging_type, clothing AS txt FROM stg_deceased_clean WHERE clothing IS NOT NULL
       UNION ALL SELECT seq, 'OTHER_OBJECT', objects FROM stg_deceased_clean WHERE objects IS NOT NULL) b
JOIN   deceased_person p  ON p.id_number = '9' || LPAD(b.seq * 10, 15, '0')
JOIN   forensic_case   fc ON fc.person_id = p.person_id
ORDER  BY b.seq, b.belonging_type;

COMMIT;

PROMPT == Rows loaded in each table ==
SELECT 'STATE' AS table_name, COUNT(*) AS rows_loaded FROM state
UNION ALL SELECT 'LOCATION', COUNT(*) FROM location
UNION ALL SELECT 'FACILITY', COUNT(*) FROM facility
UNION ALL SELECT 'DECEASED_PERSON', COUNT(*) FROM deceased_person
UNION ALL SELECT 'FORENSIC_CASE', COUNT(*) FROM forensic_case
UNION ALL SELECT 'IDENTIFYING_MARK', COUNT(*) FROM identifying_mark
UNION ALL SELECT 'BELONGING', COUNT(*) FROM belonging
UNION ALL SELECT 'RELATIVE', COUNT(*) FROM relative
UNION ALL SELECT 'DECEASED_RELATIVE', COUNT(*) FROM deceased_relative
UNION ALL SELECT 'NOTIFICATION', COUNT(*) FROM notification;
SPOOL OFF
