-- ============================================================================
-- index_plan_demo.sql - Task 5: execution plan before and after an index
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
SPOOL screenshots/04_index_plan_output.txt

SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_datetime,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS session_user
FROM dual;

-- Task 5: execution plan BEFORE and AFTER adding an index, for the visitor search by name.
-- Query: find a deceased person by name, ignoring upper/lower case.

PROMPT == Gather statistics so the optimizer knows the table size ==
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'DECEASED_PERSON');

PROMPT == BEFORE: drop the function-based index, then show the plan (expected: TABLE ACCESS FULL) ==
DROP INDEX idx_deceased_person_upper_name;
EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE' FOR
SELECT person_id, full_name FROM deceased_person WHERE UPPER(full_name) = UPPER('Jean Uwimana');
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'BEFORE', 'BASIC +COST'));

PROMPT == AFTER: create the index again, then show the plan (expected: INDEX RANGE SCAN) ==
CREATE INDEX idx_deceased_person_upper_name ON deceased_person (UPPER(full_name)) TABLESPACE &v_proj._idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'DECEASED_PERSON');
EXPLAIN PLAN SET STATEMENT_ID = 'AFTER' FOR
SELECT person_id, full_name FROM deceased_person WHERE UPPER(full_name) = UPPER('Jean Uwimana');
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'AFTER', 'BASIC +COST'));
SPOOL OFF
