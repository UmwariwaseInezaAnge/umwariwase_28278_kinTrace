# KinTrace (TraceKin)
### A Deceased Persons Identification and Family Location Support System

---

## 1. Project Identity

| Field | Details |
|---|---|
| **Project Title** | KinTrace — Deceased Persons Identification and Family Location Support System |
| **Student Name** | Umwariwase Ineza Ange |
| **Student ID** | `28278` |
| **Group** | Group i |
| **Course** | INSY 8311 — Database Development with PL/SQL (Final Exam Capstone Project) |
| **Instructor** | Eric Maniraguha |
| **Institution** | Adventist University of Central Africa (AUCA) |
| **Oracle Database** | Oracle Database 21c XE |
| **Pluggable Database (PDB)** | `I_28278_KINTRACE_DB` (`localhost:1521/i_28278_kintrace_db`) |
| **Schema Owner** | `UMWARIWASE_ADMIN` |

### Quick Navigation by Phase (Phases 0–VII)

| Phase | Milestone | Repository Locations |
|---|---|---|
| **Phase 0** | Research, Proposal & Dataset Selection | [docs/research/research_log.md](docs/research/research_log.md) · [docs/proposal/TraceKin_project_PROPOSAL.md](docs/proposal/TraceKin_project_PROPOSAL.md) · [data/dataset_card.md](data/dataset_card.md) · [docs/presentation/TraceKin_Phase_0_Presentation.pptx](docs/presentation/TraceKin_Phase_0_Presentation.pptx) |
| **Phase I** | Business Process Modeling (UML Activity Diagram) | [docs/business_process/](docs/business_process/) |
| **Phase II** | Logical Design, ERD & 3NF Normalization | [docs/design/normalization.md](docs/design/normalization.md) · [docs/design/erd.png](docs/design/erd.png) · [docs/design/data_dictionary.md](docs/design/data_dictionary.md) · [docs/design/data_quality_report.md](docs/design/data_quality_report.md) |
| **Phase III** | Oracle 21c XE PDB, User, Tablespaces & OEM | [database/setup/](database/setup/) · `screenshots/03_*.png` |
| **Phase IV** | Physical Tables, Constraints, Indexes, Views & ETL | [database/ddl/](database/ddl/) · [database/dml/](database/dml/) · [database/tests/](database/tests/) · [queries/phase4_test_queries.sql](queries/phase4_test_queries.sql) · `screenshots/04_*.png` |
| **Phase V** | PL/SQL Functions, Procedures, Packages & Window Analytics | [plsql/README.md](plsql/README.md) · [plsql/functions/](plsql/functions/) · [plsql/procedures/](plsql/procedures/) · [plsql/packages/](plsql/packages/) · [plsql/analytics/](plsql/analytics/) · [tests/](tests/) · `screenshots/05_*.png` |
| **Phase VI** | Triggers, Autonomous Auditing, TKPROF & RBAC Security | [plsql/triggers/](plsql/triggers/) · [plsql/security/](plsql/security/) · [queries/phase6_audit_queries.sql](queries/phase6_audit_queries.sql) · [trace/](trace/) · [docs/phase6_report.pdf](docs/phase6_report.pdf) · `screenshots/06_*.png` |
| **Phase VII** | Live Innovation Web App, Data Pipeline & Final Slides | [innovation/](innovation/) · [docs/pipeline/data_pipeline.png](docs/pipeline/data_pipeline.png) · [docs/presentation/GroupI_28278_Umwariwase_KinTrace_presentation.pptx](docs/presentation/GroupI_28278_Umwariwase_KinTrace_presentation.pptx) |

---

## 2. Problem Statement & Objectives

### Problem Statement
Information about identified deceased persons (particularly victims of accidental deaths in public places) is frequently fragmented across separate hospitals, mortuaries, and municipal registries. This fragmentation delays locating next of kin, makes verifying legitimate family inquiries difficult, and risks disclosing sensitive location details to unauthorized parties.

### Main Objective
To design, implement, secure, and demonstrate a centralized Oracle 21c XE database application that manages identified deceased-person records, verifies family relationships strictly inside PL/SQL before disclosing holding locations, automates 24-hour unclaimed alerts, enforces operational security rules, and provides an interactive live web interface.

### Specific Objectives
1. Register and maintain 3NF normalized records of identified deceased persons, forensic cases, identifying marks, belongings, holding facilities, and registered relatives.
2. Allow public visitors to search and verify kinship via `SP_VERIFY_VISITOR` without an account and without direct table privileges.
3. Automate 24-hour unclaimed family outreach via `PKG_KINTRACE_NOTIFY` (`BULK COLLECT` + `FORALL`) and cancel pending alerts automatically when a body is claimed via `SP_MARK_CLAIMED`.
4. Enforce Phase VI weekday/holiday DML restrictions through simple and compound triggers with autonomous auditing (`AUDIT_LOG`), least-privilege RBAC, and SQL-injection-safe dynamic queries (`SP_SEARCH_AUDIT`).
5. Deliver live operational intelligence through Phase V SQL window-function analytics and a connected Phase VII interactive full-stack web application with a privacy-guarded Gemini AI assistant.

---

## 3. Data Sources

Detailed profiling, column quality counts, and licensing terms are documented in [data/dataset_card.md](data/dataset_card.md).

- **Primary Operational Dataset — *Deceased Persons Identified Not Returned, Mexico (2005–2026)*:**
  - **Source:** Open forensic public registry dataset (Instituto Jalisciense de Ciencias Forenses / Mexican open data, stored in [data/raw/deceased_persons_mexico.xlsx](data/raw/deceased_persons_mexico.xlsx)).
  - **Licence:** Creative Commons Attribution 4.0 International (CC BY 4.0).
  - **Size:** 1,405 raw rows across 30 columns → cleaned across 24 logged steps in `CLEANING_LOG` into **1,189** unique deceased persons / forensic cases (216 exact duplicates removed), **371** identifying marks, **232** belongings, **33** states, and **64** locations.
  - **Synthetic Demo Columns:** Anonymized names, 16-digit IDs, partner hospitals/mortuaries (`8` Rwandan facilities), and `3,775` registered relatives (`3,804` kinship links) were generated strictly for operational workflow testing.
- **Secondary Statistical Reference — *CDC 2024 Mortality Multiple Cause-of-Death Public Use File*:**
  - Examined for statistical reference; 500 accidental-death sample records stored in `data/CDC_2024/accidental_deaths_sample_500.txt` (full archive excluded via `.gitignore`).

---

## 4. Business Process Model (Phase I)

- **Modeling Tool:** diagrams.net (`draw.io`) — UML Activity Diagram with swimlanes separating Institutional Staff, KinTrace Oracle Engine, and Visiting Relatives.
- **Published Interactive Diagram:** [View Published Business Process Diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&dark=auto#R%3Cmxfile%3E%3Cdiagram%20name%3D%22Page-1%22%20id%3D%22rf4b_fTu_Ps-_7FtR_-Q%22%3E7V1Zc%2BM2Ev41qkwe7OJN6tHy2NlUTapm7alNsi8pmIRExCTBkJBl769fgAQvUAclAjpsp6YqIniY6q%2BPrxsNaGLexq%2B%2FZCANf8MBjCaGFrxOzK8TwzA0w6L%2FYyNv5YjuTfnIIkMBH2sGHtH%2FIB%2FU%2BOgSBTDvXEgwjghKu4M%2BThLok84YyDK86l42x1H3r6ZgAXsDjz6I%2BqO%2Fo4CE5ahna834vyBahNVf1jV%2BJgbVxXwgD0GAV60h825i3mYYk%2FJT%2FHoLIya9Si7lffcbztYvlsGEDLnh31%2BNH6nh%2FT7PsuWd%2FvLHf5Pn6Ep3%2B4%2FhT87JWyUEAl%2FpuVlOMvwMb3GEMzqe4ISens1RFAlDeQp8lCy%2BwTl7otWMPHBBsSH8ArN5VAgkREEAEzqWYQIIeCr%2BrEaPU4wSUgBoz%2Bg%2F%2Bv1utWt7YtN3uqXHenNM%2F7HLM3KLE%2FqaABVfBoKcrGDO3n2OE8K1S6ein61CROAjfS02sqLKS8dCEkfsPP1YiuAFREsuggxGgKAXODGciD0vQC%2F044IU15ZDT5k4QsHoXFc8E2ZUnC1Jc7R%2BgTiGJHujl4QthTK59qwa5XP4EH%2BIzZWdK%2Fqifk6jC%2FQDV4d9VMP7VI1BqpG%2F5QTGitA1Kk8jH9%2FpJ74D8aXw%2FpVggubIp04AJ7Kw1o0u2NZUFdiG9gn2ILBBECNp%2BLpdeF1XGbxr2EAf3gwvkwAGXOj7SibCCyaZez%2BDgED2LXz%2FIEE5awxB70rqqjrmtFGZEzSN8sEw6NHAviTxMvPhNhSMnsjZcx%2F5IdXaEC9wAqK7ZnTWBaW55hvGKYfib0jIG1dqsCS4CxR8ReQPdju1kPLoz9aZr6%2F8ycXBW3WQUOG1bmKHf7bPNbcVR9V9AZyDZUS%2BgScYzYD%2FvCjevnILJZeeRezsdxAE1BMU9xmaVSsUAdkCkm1CtNZrUE3AOgxftj5YUvXBOqU%2B6C1taHRjlz50tKFRjtPpg3lSfaggVOlY8%2BVTjEjxlf5Zsigmy6kaolO1O07VNJR5VV2mFXmfXnW8V52e1IoGpZLjrIgTN43SlJy9z2EkboAZuWaXm%2BjKyIkxKEMbJ7ZlGmEQFG9C%2FwbNcCA7eMJBqR0%2BzoIvacQeV48iJt9nmJKfjyXi%2Bh75nmpP%2F67vFjG%2F%2BDvMEH1HmG3m0%2FiZjixTUd7s%2BK18ceM%2BDVmupUjO%2BlSICKYqOVsyI4JpX0pEOAY%2Fck%2FKl913g%2Bs%2BfHkMri2W4JmmwLcddwdXKI7avkUbriqWN1JViltvsgy8tS7gxZvmyd%2FZQONkDMHJ2JowTyFcb1pbr6cfyjdYf7dlCJUDT6iPl1LidwnaX8tkRECxBwWUEMdPy3x3MMlDkMJfk5xG501xpAoavXmJOdPJiXkvcTbC68cUrxtSDCHJsNSVbhyJrmcNRh83pFR1rJaSyXAcPVvt0Q9N0JUStp6t9l2MNu0qnWEe1egrgakk6vTB1N8bWozynKFK%2FxrMcpz8lHOqqGF2mvNFLVnGT%2Bz649RndWUTF%2BZUJsFwT2rlRyIYQ4njWDYwClfbfD%2B4vo8SkeWcUh%2FMQY0o41xomuE4Je2vxJqJmBJy34pXSfGeX6jHrCd7lVU5xPBne8qc6BHqb6IM5cegXjlbYPquqUh8libTV510UuhAX2U6QqKqubumhtYmqscIa7YMrrp3kmtZXSo73ZK0yqKdljnErHlTR0sZ1pn20J4PEKFFQg%2F90t7NGTNs6imjG34iRkGwRmd7%2FuIN5gd5hiEtU4JfNVW1yHkyU1DrYhzDWCuWnkiajoC4OLOpOP%2BzjjFLHOLVhH0v558laxmeJYy5xID4YZkO1nUgfv4g66pqb5ubmExhbsayVLGW6l3khN0LnEUWasPvIEXYVCE2r13Nmtb%2FdRRsak%2BvXcM9bhnXlurZnVPqnow%2BoJ1s7wjKZ48lduOckTPIxUut60dF%2FpmHKF1T3S9TVDZbL626r%2Bt97y9W%2FnSvG2od171WRa%2BsfVYgnBu%2FZeFZDb0VygaWow4BR2bmW80EnX%2F1tXaD%2BtmFYNs4pRdslr2pI7oBytOoSL4D6EOQw6CY4khAXDSdJ6yytKkj6SCTG1Kq87qk11PWKOPIrIuXyvJJekdZnLNBhY5kcYZ6i3toyuE%2BjiLos0qXRsLGwiRblXIrsmXOGtqnLcx04pahdtpQfmpn2tshV53HDarMnCmFVFgiFWBxlc3fe55MSzxx46cxOqCdPpx5J%2B0XtYe1x40jkDApu9iB78M8b1dEe1l0N8nWEkxKc6tSa%2BFOCUn2mgprvWdE3QHZjZOu2BclD459tn84N%2FeoMMM%2BlvydI6zb9XE8R1k8aa0yiIq0asK7H5puCDXJk7iaw1O2msOROWPgnDZ52qNccXaszxEMaCp2tihmfRV0aqNMVCyDd0DMLk2e8rS4TNvYj%2F0lBhlb8eNHAMXM%2FO4zGOMXGPwsMbwcYI9TZS3ajkzy51zM%2FPgZN%2Fk5J2V%2FzjHmyQnmTK61XYtGqMVRId5w46TsozJCNTZmO4KNqYt5gygcfRBKczjpT0LRzzAJHglzZl2%2BNmEN%2Bey%2FHrmjZ%2BZzfqYHgCxSZnYl6mhdieqassYDV%2BZiRWd6KW7r7GiEK9AIXURcNY0YtP56q2nl9BXJ%2BRuX64pr7lSZliXRtNzTMvRLNi3b7pqWIRYAFZtWBZ1aJkBtb8L2IL0KqSrVLEBRyLdEb6WspurKbE6quubP34jOmFa7J%2B1Ncgf1gcvsTcoJKl5rmdQ8WgPzcgFItWWS9KXFtrDgo7dcVJ5Aj1ClLhIUJgSyKotwC5RTARairNTmsOmfA3yVZRrKeojcC6oxM0eV890ji9kBetDap7IHosQZOktMIIW10coWh3kyO07WFWmS4IZtxN2gE4A8rHfTaSHOxr8DQhFLihFDM2vMq823jR5mo%2FbiqMOQVu68wQPRFR3Qq4EN0YgerN%2BHY%2Bey%2BbYmVDxsbaRoqcc2Rr6B4gk9S70y39DV9WItwxb9rmKu6F3QHP6%2BDoRXqzgx7ZeMeXiVWSG2dgdaITlwTFUrK71Bgfbyi1emINHeAiV5Ev0g5UBTcErq9lb29ukl2xb2%2BnvESYhgZxVyLAEUXdesw2KOJRiMftyQU9HjT8x3F2nFrWA0kakOxbzXZqEa5H3K%2FB8bZF3c81Q%2FdKsm%2FcgNoFPjE%2BSBIHuCzxWR2gnxhvtUI3zJuyA8U6Fk9BX%2BWsbsiwKfQopIsfgFgUUG4i%2F5CsURSOBh29Csa3arOhBrbtpB%2FUpZoWG6T9n6Y5ui7XZN0RDZ7VB361g7HqTaOPfZH%2FZjYy5CZe3tf88Fc54w8Z%2Fk4%2BWPSf1DeG3otyrN2blvqbqWwRQCBlu50MpHmR8d1oNrDtRJgcRdiUnVFh2tbxFmCfB8nkM1WrRP7%2BBaz%2BFHIM%2BRr8p5NIuErzVd2B7LMQ7aHqv8NgNnG9%2Bh4xK3ljmy46qTmoukks1qlduHu5sfdyN3Atq9TEIo9ihbzKlrgyz%2FTGF5uPvx8Ovdf%2B4UgSAQRd1RNY2ra8YFo9AYQ0algWDxQ65qzcPs%2FdySOmguOQVuAFEDg%2FiDAFN1MFzQRGUPhgBGkKgCQewvpc5EXbQYNKd4pihUP66pBgWxVL8tARgJwqDtss4chPtlGihEQ%2BjPOOTHl9gasvoH5EsaTGUW%2FoapNdPB%2FwM%3D%3C%2Fdiagram%3E%3C%2Fmxfile%3E)
- **Local Phase I Files:**
  - [docs/business_process/business_process_diagram.pdf](docs/business_process/business_process_diagram.pdf)
  - [docs/business_process/business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf)
  - [docs/business_process/business_process_model.drawio](docs/business_process/business_process_model.drawio)

---

## 5. Database Design (Phases II & IV)

The schema was normalized from `UNF → 1NF → 2NF → 3NF` ([docs/design/normalization.md](docs/design/normalization.md)) into **10 core operational tables** (`STATE`, `LOCATION`, `FACILITY`, `DECEASED_PERSON`, `FORENSIC_CASE`, `IDENTIFYING_MARK`, `BELONGING`, `RELATIVE`, `DECEASED_RELATIVE`, `NOTIFICATION`) plus **2 Phase VI governance tables** (`HOLIDAYS`, `AUDIT_LOG`).

- **Data Dictionary & FK Decision Table:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- **Data Quality Report:** [docs/design/data_quality_report.md](docs/design/data_quality_report.md)
- **ERD Source:** [docs/design/erd.dot](docs/design/erd.dot)

![KinTrace Final 3NF Entity-Relationship Diagram](docs/design/erd.png)

---

## 6. How to Run (Step-by-Step)

> **Security Note:** All committed SQL scripts use `<your_password>` placeholders. Never commit real credentials or `.env` files.

### Step 1 — Phase III: Create PDB, Admin User & Tablespaces
Run in SQL Developer / SQL*Plus as `SYS AS SYSDBA` (replace `<your_password>`):
```sql
@database/setup/01_create_pdb.sql
@database/setup/02_create_user.sql
@database/setup/03_tablespaces.sql
@database/setup/04_archive_log.sql
@database/setup/05_verify.sql
```

### Step 2 — Phase IV: Tables, Constraints, Indexes, ETL Cleaning, Views & Validation
Connect as `UMWARIWASE_ADMIN` to `localhost:1521/i_28278_kintrace_db`:
```sql
@database/ddl/01_create_tables.sql
@database/ddl/02_constraints.sql
@database/ddl/03_indexes.sql
@database/dml/05_staging_load.sql
-- Load CSV via SQL*Loader (or run database/dml/05b_staging_inserts_fallback.sql)
@database/dml/06_clean.sql
@database/dml/07_load_tables.sql
@database/ddl/04_views.sql
@database/tests/08_constraint_tests.sql
@database/tests/09_cascade_tests.sql
@database/tests/10_validation.sql
@queries/phase4_test_queries.sql
@queries/index_plan_demo.sql
```

### Step 3 — Phase V: PL/SQL Packages, Functions, Procedures, Analytics & Tests
```sql
@plsql/run_all.sql
@plsql/00_compile_check.sql
@tests/01_test_setup.sql
@tests/02_test_functions.sql
@tests/03_test_procedures.sql
@tests/04_test_package_and_claim.sql
@tests/05_test_report_and_cleanup.sql
```

### Step 4 — Phase VI: Triggers, Autonomous Auditing, Least-Privilege RBAC & TKPROF
```sql
@plsql/run_phase6.sql
@tests/06_test_rules.sql
@tests/07_test_security.sql
@tests/08_test_sql_injection.sql
@queries/phase6_audit_queries.sql
@trace/01_trace_transactions.sql
```

### Step 5 — Phase VII: Run the Live KinTrace Web Application
1. Copy `.env.example` to `innovation/server/.env` and enter your local Oracle passwords and optional `GEMINI_API_KEY`.
2. Install dependencies once (`cd innovation/server && npm install`, `cd innovation/client && npm install`).
3. Double-click **`start-kintrace.bat`** (or start `innovation/server` on port `4000` and `innovation/client` on port `5173`) and open **http://localhost:5173**.

---

## 7. PL/SQL, Triggers, Performance & Security Summary (Phases V & VI)

- **Design Answers:** [plsql/README.md](plsql/README.md) · **Phase VI Full Report:** [docs/phase6_report.pdf](docs/phase6_report.pdf)
- **Functions (6):** `FN_IS_VALID_ID`, `FN_FIND_PERSON`, `FN_IS_RELATIVE_VERIFIED`, `FN_HOURS_UNCLAIMED`, `FN_FACILITY_TEXT`, `FN_DAY_STATUS`.
- **Procedures (9):** `SP_VERIFY_VISITOR` (public identity gate), `SP_REGISTER_DECEASED` (atomic registration with ≥3 relatives), `SP_ADD_RELATIVE`, `SP_MARK_CLAIMED` (`FOR UPDATE` row lock + notification cancellation), `SP_AUDIT_LOG` (`PRAGMA AUTONOMOUS_TRANSACTION`), `SP_AUDIT_SET_ROWS`, `SP_ENFORCE_RULE`, `SP_SEARCH_AUDIT` (SQL-injection-safe `SYS_REFCURSOR`), `SP_TEST_RECORD`.
- **Packages (3):** `PKG_KINTRACE_CONFIG` (centralized constants & error codes), `PKG_KINTRACE_NOTIFY` (`BULK COLLECT LIMIT 500` + `FORALL` batch alerts + private `build_message`), `PKG_KINTRACE_RULES`.
- **Window-Function Analytics (5):** `RANK()` / `DENSE_RANK()` facility workload, cumulative `SUM() OVER`, `LAG()` / `LEAD()` daily changes, `ROW_NUMBER() OVER (PARTITION BY state_name)` top 3 locations per state, and `NTILE(4)` age quartiles.
- **Triggers (6):** 5 statement-level triggers (`DECEASED_PERSON`, `RELATIVE`, `DECEASED_RELATIVE`, `IDENTIFYING_MARK`, `BELONGING`) + 1 compound trigger (`TRG_FORENSIC_CASE_RULES`) blocking weekday (`ORA-20101`) and public holiday (`ORA-20102`) DML while persisting every attempt in `AUDIT_LOG`.
- **TKPROF Proof ([trace/README.md](trace/README.md)):** `FORALL` inserted **3,798** notifications in **8 SQL executions** (`0.21s`), and `BULK COLLECT` fetched **3,798** rows in **8 fetches** (`0.06s`).
- **Least-Privilege RBAC & SQL Injection:** Separate roles (`KT_VISITOR_ROLE`, `KT_ADMIN_ROLE`, `KT_AUDITOR_ROLE`) enforce strict separation of duties. Dynamic `ORDER BY` in `SP_SEARCH_AUDIT` is protected by bind variables, a 5-column allowlist (`ORA-20105`), and `DBMS_ASSERT.SIMPLE_SQL_NAME`.
- **Automated Verification:** **111 / 111** tests passed in `TEST_LOG`.

---

## 8. Innovation — Live Full-Stack KinTrace Web App + Gemini AI (Phase VII)

Full documentation, architecture, and live screenshots are in [innovation/README.md](innovation/README.md).

- **Technology Upgrade Note (Phase 0 → Phase VII):** In Phase 0, a Java Swing desktop app with JDBC was proposed. For Phase VII, the innovation was upgraded to a responsive **React + Vite + Tailwind CSS + Recharts** web application backed by a **Node.js + Express + `node-oracledb` (Thin Mode)** API and an embedded **Google Gemini AI Assistant** (`@google/genai`). A browser-based web application directly fits KinTrace's real-world mission because grieving families cannot install a Java desktop client to search for a loved one, while institutional staff and auditors gain rich interactive analytics, real-time audit visualizations, and role-based access in one unified portal.
- **Strict PL/SQL Integrity:** All business rules stay inside Oracle PL/SQL. The backend uses separate least-privilege Oracle pools (`visitor`, `employee`, `auditor`, `owner`), calls `SP_VERIFY_VISITOR` directly for public searches, never bypasses Phase VI triggers, and keeps all credentials in gitignored `.env`.

---

## 9. Data Pipeline, Challenges & Future Work

![KinTrace End-to-End Data Pipeline](docs/pipeline/data_pipeline.png)

*(Editable source: [docs/pipeline/data_pipeline.drawio](docs/pipeline/data_pipeline.drawio))*

### Challenges Faced & How They Were Solved
1. **Messy Real-World Forensic Data:** The raw Mexico dataset contained 216 exact duplicate rows, inconsistent text markers (`S/D`, `ANONIMIZADO`), mixed age formats (`60-65` vs `103`), and spelling variants across skin/eye/complexion columns. *Solution:* Built a dedicated text-only staging table (`STG_DECEASED_RAW`) and a transparent 24-step PL/SQL cleaning pipeline logged to `CLEANING_LOG`, producing 1,189 validated 3NF records with zero orphans.
2. **Capturing Exact Row Counts Without Mutating-Table Errors:** Auditing per row with a simple trigger would flood `AUDIT_LOG`, while a statement-level trigger cannot see row counts. *Solution:* Implemented `TRG_FORENSIC_CASE_RULES` as an Oracle `COMPOUND TRIGGER` paired with `PRAGMA AUTONOMOUS_TRANSACTION` in `SP_AUDIT_LOG` and `SP_AUDIT_SET_ROWS`.
3. **Testing Date-Dependent Weekday/Holiday Rules Safely:** Evaluating weekday, weekend, and holiday denials on any given day without weakening production security. *Solution:* Added session-private `PKG_KINTRACE_RULES.SET_TEST_DATE` accessible strictly to the DBA owner (never granted to any role) and logged `RULE_DATE` in every `AUDIT_LOG` row.
4. **Protecting Dynamic Sorting Against SQL Injection:** `SP_SEARCH_AUDIT` needed dynamic `ORDER BY`, which cannot be bound directly. *Solution:* Combined bind variables for filter predicates, a strict 5-column allowlist raising `ORA-20105`, and `DBMS_ASSERT.SIMPLE_SQL_NAME`.

### Future Work
1. **Automated Scheduling & Real Messaging Gateway:** Enable Oracle `DBMS_SCHEDULER` (running `PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS` hourly) and integrate a licensed SMS/Email gateway (Twilio / local telecom API) for real-time relative outreach.
2. **National ID & Biometric Integration:** Connect `FN_IS_VALID_ID` and `SP_VERIFY_VISITOR` to official government civil-registry APIs (e.g., NIDA) so kinship verification is backed by authoritative civil records.
3. **Cloud Deployment & High Availability:** Migrate `I_28278_KINTRACE_DB` to Oracle Cloud Infrastructure (OCI) Autonomous Database with automated backups, HTTPS termination, and multi-hospital SSO authentication.

---

## 10. Repository Structure

```text
umwariwase_28278_kinTrace/
├── README.md
├── .env.example
├── .gitignore
├── start-kintrace.bat
├── data/               # raw/, staging/, CDC_2024/, scripts/, dataset_card.md
├── docs/
│   ├── research/       # research_log.md
│   ├── proposal/       # TraceKin_project_PROPOSAL.md
│   ├── business_process/
│   ├── design/         # normalization.md, erd.png, erd.dot, data_dictionary.md, data_quality_report.md
│   ├── pipeline/       # data_pipeline.png, data_pipeline.drawio
│   ├── presentation/   # Phase 0 & Final 10-slide presentation (.pptx)
│   └── phase6_report.pdf
├── database/           # setup/, ddl/, dml/, tests/
├── plsql/              # README.md, procedures/, functions/, packages/, analytics/, triggers/, security/
├── queries/            # phase4_test_queries.sql, index_plan_demo.sql, phase6_audit_queries.sql
├── tests/              # Phase V & Phase VI test scripts and test plans
├── trace/              # 01_trace_transactions.sql, tx1_register.prf, tx2_bulk.prf, README.md
├── innovation/         # README.md, server/, client/, screenshots/
└── screenshots/        # Phase III, IV, V, VI live Oracle evidence PNGs (showing I_28278_KINTRACE_DB)
```

---

## 11. References (APA Format)

- Centers for Disease Control and Prevention (CDC), National Center for Health Statistics. (2025). *Mortality Multiple Cause-of-Death Public Use File, 2024*. U.S. Department of Health and Human Services. https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm
- Government of the Republic of Rwanda. (2026). *Official Public Holidays in Rwanda*. https://www.gov.rw/holidays
- Instituto Jalisciense de Ciencias Forenses / Datos Abiertos México. (2026). *Deceased Persons Identified Not Returned (2005–2026)* [Dataset, CC BY 4.0].
- Oracle Corporation. (2021). *Oracle Database 21c PL/SQL Language Reference*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
- Oracle Corporation. (2021). *Oracle Database 21c SQL Tuning Guide: Using SQL Trace and TKPROF*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/tgsql/
- Oracle Corporation. (2021). *Oracle Database 21c Security Guide: Configuring Privilege and Role Authorization*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/dbseg/
- Oracle Corporation. (2024). *node-oracledb 6 Documentation (Thin Mode Driver for Node.js)*. https://node-oracledb.readthedocs.io/
- OWASP Foundation. (2024). *SQL Injection Prevention Cheat Sheet*. https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html
