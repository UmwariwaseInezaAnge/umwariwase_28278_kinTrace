-- ============================================================================
-- run_phase6.sql - Create all Phase VI triggers, auditing, and security objects
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase VI)
-- ============================================================================
-- Phase VI: creates everything in dependency order. Run from the repository root AFTER Phases IV and V.
@plsql/triggers/01_create_holidays_audit.sql
@plsql/triggers/02_pkg_kintrace_rules.sql
@plsql/triggers/03_fn_day_status.sql
@plsql/triggers/04_sp_audit_log.sql
@plsql/triggers/05_sp_enforce_rule.sql
@plsql/triggers/06_simple_triggers.sql
@plsql/triggers/07_trg_forensic_case_compound.sql
@plsql/security/08_sp_search_audit.sql
@plsql/security/09_roles_users_grants.sql
