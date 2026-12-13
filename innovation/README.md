# KinTrace Web Application — Full-Stack Oracle 21c XE + Gemini AI

**Student:** Umwariwase Ineza Ange (ID: 28278, Group i)  
**Course:** INSY 8311 — Database Development with PL/SQL (AUCA)  
**Oracle PDB:** `I_28278_KINTRACE_DB` (`localhost:1521/i_28278_kintrace_db`)

---

## 1. Architecture Overview

The KinTrace web application is built directly inside this repository under `innovation/` while preserving all Phase 0–VI SQL scripts, datasets, diagrams, and documentation intact.

```text
umwariwase_28278-kinTrace/
├── innovation/
│   ├── server/          # Secure Node.js + Express + Oracle Thin Mode + Gemini AI API (port 4000)
│   ├── client/          # React + Vite + Tailwind CSS + Recharts + Lucide UI (port 5173)
│   ├── screenshots/     # Live web application evidence screenshots
│   └── README.md
├── .env.example         # Environment configuration template (safe to commit)
├── .gitignore           # Excludes .env, node_modules, build artifacts, and secrets
└── start-kintrace.bat   # One-click local Windows launcher
```

### Security & Least-Privilege Design
- **Zero credentials in frontend code**: All Oracle database connections and Gemini API calls execute strictly on the backend (`app/server`).
- **Role-Scoped Oracle Connection Pools**:
  - **Visitor Pool**: Used exclusively by `POST /api/public/verify` to execute `UMWARIWASE_ADMIN.SP_VERIFY_VISITOR` — zero direct table SELECTs.
  - **Employee Pool (`KT_EMPLOYEE1` / `KT_ADMIN_ROLE`)**: Handles institutional record operations subject to Phase VI weekday/holiday triggers and autonomous audit logging.
  - **Auditor Pool (`KT_AUDITOR` / `KT_AUDITOR_ROLE`)**: Powers `/api/audit/*` (`AUDIT_LOG`, `VW_AUDIT_SUMMARY`, and SQL-injection-safe `SP_SEARCH_AUDIT` via `SYS_REFCURSOR`).
  - **Schema Owner Pool (`UMWARIWASE_ADMIN`)**: Powers read-only Phase V window-function analytics, 24-hour notification dispatch (`PKG_KINTRACE_NOTIFY`), and DBA holiday governance.
- **Privacy-Guarded Gemini AI Assistant**: Uses `GEMINI_API_KEY` from `app/server/.env` on the backend only. Never receives private deceased-person or relative records, never bypasses `SP_VERIFY_VISITOR`, and falls back gracefully to KinTrace Safe Guide Mode if `GEMINI_API_KEY` is not yet configured.

---

## 2. Implemented Features

1. **Public Landing Page & Prominent FIND SOMEONE** (`/`) — Visitors enter a deceased person's full name or 16-digit ID plus their own 16-digit ID to verify kinship strictly via `SP_VERIFY_VISITOR`, displaying `GRANTED`, `DENIED`, `NOT_FOUND`, or `AMBIGUOUS` securely.
2. **Administration Dashboard** (`/admin`) — Protected workspace for Deceased Persons (with full forensic drawer & atomic `SP_REGISTER_DECEASED` modal requiring ≥3 relatives), Forensic Cases & Claiming (`VW_CASE_REPORT`, `FN_HOURS_UNCLAIMED`, `SP_MARK_CLAIMED`), Relatives Directory (`SP_ADD_RELATIVE`), and Facilities (`VW_FACILITY_SUMMARY`).
3. **Notifications Portal** (`/notifications`) — Live `VW_UNCLAIMED_OVER_24H` queue, `NOTIFICATION` dispatch log, and `PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS` (`BULK COLLECT` + `FORALL`) batch runner.
4. **Business Rules & Public Holidays** (`/rules`) — Live `FN_DAY_STATUS()` evaluator (with interactive date tester), `VW_UPCOMING_HOLIDAYS`, `HOLIDAYS` management, and live `USER_TRIGGERS` matrix.
5. **Audit & Security Monitoring** (`/audit`) — Real Oracle `AUDIT_LOG` telemetry via `KT_AUDITOR`, Recharts visualizations, live `SP_SEARCH_AUDIT` search with interactive `ORA-20105` SQL-injection protection test, and RBAC Grants matrix.
6. **Analytics Dashboard** (`/analytics`) — Live execution of all 5 Phase V Oracle window-function analytics (`RANK`/`DENSE_RANK`, cumulative `SUM() OVER`, `LAG`/`LEAD`, `ROW_NUMBER()` top 3 places per state, `NTILE(4)` age quartiles) plus demographic & intake charts.
7. **Project Showcase (Phases 0–VI)** (`/showcase`) — Interactive academic timeline, embedded Phase II ERD diagrams from `docs/design/`, live Oracle `USER_OBJECTS` inventory, `CLEANING_LOG` (24 ETL steps), and `TEST_LOG` summary.
8. **Integrated Gemini AI Assistant** — Floating privacy-guarded assistant across all pages.

---

## 3. Setup & Running Locally

### Prerequisites
- Oracle Database 21c XE running with PDB `I_28278_KINTRACE_DB` on `localhost:1521`
- Node.js 20+ (LTS)

### Configuration
1. Copy `.env.example` to `innovation/server/.env`:
   ```powershell
   Copy-Item .env.example innovation\server\.env
   ```
2. Update `innovation/server/.env` with your local Oracle credentials (`<your_password>`) and optional `GEMINI_API_KEY` (to activate live Google Gemini responses). Never commit `.env`.

### Install Dependencies
```powershell
cd innovation\server
npm install

cd ..\client
npm install
```

### Run Backend & Frontend
Option A — Double-click `start-kintrace.bat` from the repository root.

Option B — Run manually in two terminals:
```powershell
# Terminal 1 (Backend API — port 4000)
cd innovation\server
npm start

# Terminal 2 (Frontend UI — port 5173)
cd innovation\client
npm run dev
```

Open **http://localhost:5173** in your browser.

### Live Web Application Screenshots
- `screenshots/01_landing_find_someone.png` — Public Landing Page & FIND SOMEONE portal
- `screenshots/02_find_someone_granted.png` — Live `SP_VERIFY_VISITOR` verification (`STATUS: GRANTED`)
- `screenshots/03_audit_and_landing_verified.png` — Verified responsive navigation & portal layout
