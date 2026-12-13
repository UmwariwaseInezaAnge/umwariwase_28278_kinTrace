-- ============================================================================
-- run_all.sql - Compile all Phase V PL/SQL objects in dependency order
-- Name       : Umwariwase Ineza Ange
-- Student ID : 28278
-- Group      : i
-- Project    : KinTrace (Deceased Body Identification and Relative Tracing)
-- Course     : INSY 8311 - Database Development with PL/SQL (Final Exam, Phase V)
-- ============================================================================
-- Compiles all Phase V objects in dependency order. Run from the repository root.
@plsql/packages/01_pkg_kintrace_config.sql
@plsql/functions/02_fn_is_valid_id.sql
@plsql/functions/03_fn_find_person.sql
@plsql/functions/04_fn_is_relative_verified.sql
@plsql/functions/05_fn_hours_unclaimed.sql
@plsql/functions/06_fn_facility_text.sql
@plsql/packages/07_pkg_kintrace_notify_spec.sql
@plsql/packages/08_pkg_kintrace_notify_body.sql
@plsql/procedures/09_sp_add_relative.sql
@plsql/procedures/10_sp_register_deceased.sql
@plsql/procedures/11_sp_verify_visitor.sql
@plsql/procedures/12_sp_mark_claimed.sql
@plsql/00_compile_check.sql
