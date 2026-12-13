import React, { useState, useEffect } from 'react';
import {
  Layers,
  Database,
  CheckCircle2,
  FileCode2,
  GitBranch,
  ShieldCheck,
  Sparkles,
  Award,
  BookOpen,
  Table2,
} from 'lucide-react';
import { apiFetch, formatNumber } from '../lib/api';

const PHASES = [
  {
    id: 'Phase 0',
    title: 'Research, Datasets & Project Proposal',
    badge: 'Foundation',
    summary:
      'Defined KinTrace (TraceKin) to solve fragmented institutional records for identified deceased persons. Evaluated real public datasets: Deceased Persons Identified Not Returned, Mexico (1,405 records, CC-BY-4.0) and CDC 2024 Mortality sample (500 records).',
    highlights: [
      'Dual-portal concept: Public Family Portal + Institutional Portal',
      'Strict privacy rule: official confirmation stays with authorities; zero cause-of-death disclosure',
      'Deliverables: TraceKin_project_PROPOSAL.md, Phase 0 Presentation, dataset_card.md',
    ],
  },
  {
    id: 'Phase I',
    title: 'Business Process Modeling (UML Activity Diagram)',
    badge: 'Workflow',
    summary:
      'Modeled end-to-end operational flows in diagrams.net (draw.io): deceased intake & registration, visitor search & 16-digit ID verification, 24-hour unclaimed monitoring, relative notifications, and formal claiming.',
    highlights: [
      'Swimlanes separating Institutional Staff, KinTrace Database Engine, and Visiting Relatives',
      'Decision gateways for GRANTED / DENIED / NOT_FOUND / AMBIGUOUS verification outcomes',
      'Deliverables: business_process_model.drawio, diagram PDF, explanation PDF',
    ],
  },
  {
    id: 'Phase II',
    title: 'Logical Database Design & 3NF Normalization',
    badge: 'Data Modeling',
    summary:
      'Normalized the 30-column raw Mexico dataset from UNF → 1NF → 2NF → 3NF into 10 core operational entities, removing repeating mark/belonging columns, splitting non-atomic age ranges into age_min/age_max, and introducing surrogate identity keys.',
    highlights: [
      '10 core 3NF tables: STATE, LOCATION, FACILITY, DECEASED_PERSON, FORENSIC_CASE, IDENTIFYING_MARK, BELONGING, RELATIVE, DECEASED_RELATIVE, NOTIFICATION',
      'Many-to-many kinship modeled via DECEASED_RELATIVE (supporting shared relatives across cases)',
      'Deliverables: ERD diagrams, Data Dictionary, Normalization walkthrough, Data Quality Report',
    ],
  },
  {
    id: 'Phase III',
    title: 'Oracle 21c XE PDB & Storage Architecture',
    badge: 'DBA Setup',
    summary:
      'Provisioned dedicated Pluggable Database I_28278_KINTRACE_DB on Oracle 21c XE with dedicated admin account UMWARIWASE_ADMIN, separate kintrace_data and kintrace_idx tablespaces, ARCHIVELOG mode, and Enterprise Manager Express monitoring.',
    highlights: [
      'Dedicated PDB: I_28278_KINTRACE_DB on localhost:1521',
      'Separated data and index tablespaces for storage isolation and tuning',
      'Verified ARCHIVELOG configuration and OEM Express dashboard',
    ],
  },
  {
    id: 'Phase IV',
    title: 'Physical Schema, ETL Cleaning & Validation',
    badge: 'ETL & Integrity',
    summary:
      'Created all tables with named PK, FK, UQ, CK, and NN constraints (zero system-generated names), custom indexes, and 4 views. Cleaned 1,405 raw rows in STG_DECEASED_RAW across 24 logged steps into 1,189 deduplicated operational records.',
    highlights: [
      '216 exact duplicate rows removed; 1,405 S/D & ANONIMIZADO markers standardized to NULL',
      '4 views including READ ONLY VW_PUBLIC_DECEASED_INFO and VW_UNCLAIMED_OVER_24H',
      'All constraints ENABLED VALIDATE with constraint & cascade test proofs',
    ],
  },
  {
    id: 'Phase V',
    title: 'PL/SQL Subprograms, Packages & Window Analytics',
    badge: 'PL/SQL Engine',
    summary:
      'Built 6 functions, 4 transactional procedures (SAVEPOINT/ROLLBACK/FOR UPDATE), 2 modular packages (PKG_KINTRACE_CONFIG & PKG_KINTRACE_NOTIFY with BULK COLLECT / FORALL), and 5 analytical window-function queries.',
    highlights: [
      'SP_VERIFY_VISITOR: read-only identity gate used directly by this web application',
      'SP_REGISTER_DECEASED: atomic registration requiring ≥3 relatives per deceased person',
      'SP_MARK_CLAIMED + PKG_KINTRACE_NOTIFY: row locking, batch SMS generation, auto-cancellation',
    ],
  },
  {
    id: 'Phase VI',
    title: 'Triggers, Autonomous Auditing, TKPROF & RBAC Security',
    badge: 'Governance',
    summary:
      'Implemented weekday & public holiday DML enforcement via 5 simple triggers + 1 compound trigger (TRG_FORENSIC_CASE_RULES), PRAGMA AUTONOMOUS_TRANSACTION auditing, SQL Trace/TKPROF benchmarking, least-privilege roles, and SQL-injection-safe SP_SEARCH_AUDIT.',
    highlights: [
      '3 least-privilege roles: KT_VISITOR_ROLE, KT_ADMIN_ROLE, KT_AUDITOR_ROLE',
      'Autonomous AUDIT_LOG persists DENIED attempts even when DML rolls back',
      'Dynamic ORDER BY protected by allowlist + DBMS_ASSERT.SIMPLE_SQL_NAME (ORA-20105)',
    ],
  },
];

export default function PhasesShowcasePage() {
  const [live, setLive] = useState(null);
  const [selectedPhase, setSelectedPhase] = useState(PHASES[0].id);
  const [objectFilter, setObjectFilter] = useState('ALL');

  useEffect(() => {
    apiFetch('/api/public/phases')
      .then((res) => setLive(res))
      .catch(() => {});
  }, []);

  const currentPhase = PHASES.find((p) => p.id === selectedPhase) || PHASES[0];
  const objectTypes = ['ALL', 'TABLE', 'VIEW', 'FUNCTION', 'PROCEDURE', 'PACKAGE', 'TRIGGER'];
  const filteredObjects = (live?.objects || []).filter(
    (o) => objectFilter === 'ALL' || o.type === objectFilter
  );

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-8">
      {/* Academic Banner */}
      <div className="kt-purple-banner rounded-3xl p-8 text-white shadow-xl shadow-purple-900/15">
        <div className="flex flex-col gap-6 lg:flex-row lg:items-center lg:justify-between">
          <div className="space-y-2 max-w-2xl">
            <div className="inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-xs font-semibold">
              <Award className="h-4 w-4 text-purple-200" />
              <span>AUCA · INSY 8311 Database Development with PL/SQL</span>
            </div>
            <h1 className="font-display text-3xl font-extrabold sm:text-4xl">
              KinTrace Project Showcase (Phases 0–VI)
            </h1>
            <p className="text-sm text-purple-100/90 leading-relaxed">
              Complete academic engineering journey by <strong>Umwariwase Ineza Ange (ID 28278, Group i)</strong> —
              from problem discovery and 3NF modeling to a live Oracle 21c XE full-stack application with Gemini AI.
            </p>
          </div>

          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 text-center">
            <div className="rounded-2xl bg-white/12 p-4 backdrop-blur">
              <div className="font-display text-2xl font-extrabold">{live?.objects?.length ?? '—'}</div>
              <div className="text-[11px] text-purple-100">Live Oracle Objects</div>
            </div>
            <div className="rounded-2xl bg-white/12 p-4 backdrop-blur">
              <div className="font-display text-2xl font-extrabold">
                {live ? `${live.testSummary.passedTests}/${live.testSummary.totalTests}` : '—'}
              </div>
              <div className="text-[11px] text-purple-100">PL/SQL Tests Passed</div>
            </div>
            <div className="col-span-2 sm:col-span-1 rounded-2xl bg-white/12 p-4 backdrop-blur">
              <div className="font-display text-2xl font-extrabold">{live?.cleaningLog?.length ?? '—'}</div>
              <div className="text-[11px] text-purple-100">ETL Cleaning Steps</div>
            </div>
          </div>
        </div>
      </div>

      {/* Interactive Phase Selector */}
      <div className="space-y-4">
        <div className="flex flex-wrap gap-2">
          {PHASES.map((ph) => {
            const active = ph.id === selectedPhase;
            return (
              <button
                key={ph.id}
                onClick={() => setSelectedPhase(ph.id)}
                className={`rounded-xl px-4 py-2.5 text-xs font-bold transition ${
                  active
                    ? 'bg-purple-700 text-white shadow-md shadow-purple-700/25'
                    : 'bg-white border border-purple-200 text-purple-900 hover:bg-purple-50'
                }`}
              >
                {ph.id}
              </button>
            );
          })}
        </div>

        <div className="kt-card rounded-3xl p-6 sm:p-8 grid gap-6 lg:grid-cols-12">
          <div className="lg:col-span-7 space-y-4">
            <div className="flex items-center gap-2">
              <span className="rounded-full bg-purple-100 px-3 py-1 text-xs font-bold text-purple-800">
                {currentPhase.id}
              </span>
              <span className="rounded-full border border-purple-200 bg-purple-50 px-3 py-1 text-xs font-semibold text-purple-700">
                {currentPhase.badge}
              </span>
            </div>
            <h2 className="font-display text-2xl font-extrabold text-purple-950">{currentPhase.title}</h2>
            <p className="text-sm leading-relaxed text-slate-600">{currentPhase.summary}</p>
            <ul className="space-y-2.5 pt-1">
              {currentPhase.highlights.map((h, i) => (
                <li key={i} className="flex items-start gap-2.5 text-xs font-medium text-slate-700">
                  <CheckCircle2 className="h-4 w-4 shrink-0 text-purple-600 mt-0.5" />
                  <span>{h}</span>
                </li>
              ))}
            </ul>
          </div>

          <div className="lg:col-span-5 rounded-2xl border border-purple-100 bg-purple-50/50 p-5 flex flex-col justify-between space-y-4">
            <div className="flex items-center gap-2 text-purple-900 font-bold text-xs uppercase tracking-wider">
              <Database className="h-4 w-4 text-purple-700" />
              <span>Verified Database Blueprint</span>
            </div>
            <div className="grid grid-cols-2 gap-2.5 text-xs">
              <MetaBox label="PDB" value="I_28278_KINTRACE_DB" />
              <MetaBox label="Schema Owner" value="UMWARIWASE_ADMIN" />
              <MetaBox label="Raw → Clean" value="1,405 → 1,189 rows" />
              <MetaBox label="Relatives Rule" value="≥ 3 per deceased" />
              <MetaBox label="Alert SLA" value="24 hours unclaimed" />
              <MetaBox label="DML Guard" value="Weekends only" />
            </div>
            <p className="text-[11px] text-slate-500">
              All existing Phase 0–VI SQL scripts, datasets, and documentation remain untouched in this repository.
            </p>
          </div>
        </div>
      </div>

      {/* Phase II ERD Visual Diagrams (served directly from docs/design/) */}
      <div className="space-y-4">
        <div>
          <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
            Phase II Architecture Diagrams
          </span>
          <h2 className="mt-1 font-display text-2xl font-extrabold text-purple-950">
            Entity-Relationship Diagrams (3NF Logical &amp; Physical)
          </h2>
        </div>
        <div className="grid gap-6 lg:grid-cols-2">
          <div className="kt-card overflow-hidden rounded-2xl">
            <div className="border-b border-purple-100 bg-purple-50/50 px-5 py-3 text-xs font-bold text-purple-900">
              Logical 3NF ERD — docs/design/erd_phase2_logical.png
            </div>
            <div className="p-4 bg-white">
              <img
                src="/assets/docs/erd_phase2_logical.png"
                alt="KinTrace Phase II Logical ERD"
                className="w-full rounded-xl border border-purple-100 object-contain max-h-[380px]"
              />
            </div>
          </div>
          <div className="kt-card overflow-hidden rounded-2xl">
            <div className="border-b border-purple-100 bg-purple-50/50 px-5 py-3 text-xs font-bold text-purple-900">
              Relational Schema ERD — docs/design/erd.png
            </div>
            <div className="p-4 bg-white">
              <img
                src="/assets/docs/erd.png"
                alt="KinTrace Relational ERD"
                className="w-full rounded-xl border border-purple-100 object-contain max-h-[380px]"
              />
            </div>
          </div>
        </div>
      </div>

      {/* Live Oracle Object Inventory + ETL Cleaning Log */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="kt-card overflow-hidden rounded-2xl lg:col-span-7">
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-purple-100 bg-purple-50/50 px-5 py-4">
            <div className="flex items-center gap-2">
              <FileCode2 className="h-5 w-5 text-purple-700" />
              <div>
                <h3 className="font-display text-base font-bold text-purple-950">
                  Live Oracle Schema Inventory (USER_OBJECTS)
                </h3>
                <p className="text-xs text-slate-500">Queried directly from I_28278_KINTRACE_DB</p>
              </div>
            </div>
            <div className="flex flex-wrap gap-1">
              {objectTypes.map((t) => (
                <button
                  key={t}
                  onClick={() => setObjectFilter(t)}
                  className={`rounded-lg px-2 py-1 text-[10px] font-bold ${
                    objectFilter === t
                      ? 'bg-purple-700 text-white'
                      : 'bg-white border border-purple-200 text-purple-800'
                  }`}
                >
                  {t}
                </button>
              ))}
            </div>
          </div>
          <div className="max-h-96 overflow-y-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase text-purple-900">
                <tr>
                  <th className="px-4 py-2.5">Object Type</th>
                  <th className="px-4 py-2.5">Object Name</th>
                  <th className="px-4 py-2.5 text-right">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {filteredObjects.map((o, i) => (
                  <tr key={`${o.type}-${o.name}-${i}`} className="hover:bg-purple-50/35">
                    <td className="px-4 py-2 font-semibold text-purple-700">{o.type}</td>
                    <td className="px-4 py-2 font-mono font-bold text-slate-900">{o.name}</td>
                    <td className="px-4 py-2 text-right">
                      <span className="rounded-full bg-emerald-100 px-2.5 py-0.5 text-[10px] font-bold text-emerald-800">
                        {o.status}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        <div className="kt-card overflow-hidden rounded-2xl lg:col-span-5">
          <div className="flex items-center gap-2 border-b border-purple-100 bg-purple-50/50 px-5 py-4">
            <Table2 className="h-5 w-5 text-purple-700" />
            <div>
              <h3 className="font-display text-base font-bold text-purple-950">
                Phase IV ETL Cleaning Log (CLEANING_LOG)
              </h3>
              <p className="text-xs text-slate-500">Live audit of 1,405 → 1,189 cleansing steps</p>
            </div>
          </div>
          <div className="max-h-96 overflow-y-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase text-purple-900">
                <tr>
                  <th className="px-4 py-2.5">#</th>
                  <th className="px-4 py-2.5">Cleansing Step</th>
                  <th className="px-4 py-2.5 text-right">Rows</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {(live?.cleaningLog || []).map((c) => (
                  <tr key={c.stepNo} className="hover:bg-purple-50/35">
                    <td className="px-4 py-2 font-mono text-purple-700">{c.stepNo}</td>
                    <td className="px-4 py-2 text-slate-700">{c.stepName}</td>
                    <td className="px-4 py-2 text-right font-mono font-bold text-purple-900">
                      {formatNumber(c.rowsChanged)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  );
}

function MetaBox({ label, value }) {
  return (
    <div className="rounded-xl bg-white border border-purple-100 p-2.5">
      <div className="text-[10px] font-bold uppercase text-slate-400">{label}</div>
      <div className="mt-0.5 font-mono text-xs font-bold text-purple-950">{value}</div>
    </div>
  );
}
