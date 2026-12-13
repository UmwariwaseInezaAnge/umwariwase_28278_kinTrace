import React, { useState, useEffect } from 'react';
import {
  BarChart3,
  Users,
  Clock,
  CheckCircle2,
  Building2,
  MapPin,
  RefreshCw,
  Tag,
} from 'lucide-react';
import {
  ResponsiveContainer,
  BarChart,
  Bar,
  AreaChart,
  Area,
  ComposedChart,
  Line,
  PieChart,
  Pie,
  Cell,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
} from 'recharts';
import ProtectedGate from '../components/ProtectedGate';
import { apiFetch, formatNumber } from '../lib/api';

const PURPLE_PALETTE = ['#5b21b6', '#7c3aed', '#a855f7', '#c084fc', '#4c1d95', '#8b5cf6'];

function AnalyticsContent() {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [selectedState, setSelectedState] = useState('ALL');

  const loadAnalytics = async () => {
    setLoading(true);
    try {
      const res = await apiFetch('/api/analytics/dashboard');
      setData(res);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadAnalytics();
  }, []);

  if (loading && !data) {
    return (
      <div className="mx-auto max-w-7xl px-4 py-16 text-center text-sm text-purple-700 font-semibold">
        Running live Oracle Phase V window-function analytics against I_28278_KINTRACE_DB...
      </div>
    );
  }

  const k = data?.kpis;
  const uniqueStates = Array.from(new Set((data?.topPlacesPerState || []).map((p) => p.stateName))).sort();
  const filteredPlaces =
    selectedState === 'ALL'
      ? (data?.topPlacesPerState || []).slice(0, 18)
      : (data?.topPlacesPerState || []).filter((p) => p.stateName === selectedState);

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-6">
      {/* Header */}
      <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
        <div>
          <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
            Phase V SQL Window Functions · 100% Live Oracle 21c XE Data
          </span>
          <h1 className="mt-1 font-display text-3xl font-extrabold text-purple-950">
            Institutional Analytics Dashboard
          </h1>
          <p className="mt-1 text-sm text-slate-600">
            Real-time decision intelligence powered by <code className="font-mono text-purple-800">RANK()</code>,{' '}
            <code className="font-mono text-purple-800">DENSE_RANK()</code>,{' '}
            <code className="font-mono text-purple-800">SUM() OVER</code>,{' '}
            <code className="font-mono text-purple-800">LAG()/LEAD()</code>,{' '}
            <code className="font-mono text-purple-800">ROW_NUMBER()</code>, and{' '}
            <code className="font-mono text-purple-800">NTILE(4)</code>.
          </p>
        </div>

        <button
          onClick={loadAnalytics}
          className="inline-flex items-center gap-2 self-start rounded-xl border border-purple-200 bg-white px-4 py-2.5 text-xs font-bold text-purple-800 hover:bg-purple-50"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          Recompute Live Queries
        </button>
      </div>

      {/* KPI Cards */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
        <StatTile label="Deceased Persons" value={formatNumber(k?.totalDeceased)} sub={`${formatNumber(k?.totalCases)} forensic cases`} icon={Users} />
        <StatTile label="Unclaimed Cases" value={formatNumber(k?.unclaimedCases)} sub={`${formatNumber(k?.overdue24h)} overdue > 24h`} icon={Clock} />
        <StatTile label="Claimed Cases" value={formatNumber(k?.claimedCases)} sub="Completed handovers" icon={CheckCircle2} />
        <StatTile label="Registered Relatives" value={formatNumber(k?.totalRelatives)} sub={`${formatNumber(k?.totalLinks)} family links`} icon={Building2} />
        <StatTile label="Forensic Traits" value={formatNumber((k?.totalMarks || 0) + (k?.totalBelongings || 0))} sub={`${k?.totalMarks} marks · ${k?.totalBelongings} items`} icon={Tag} />
      </div>

      {/* Analytics 01: Facility Ranking (RANK & DENSE_RANK) + Gender Distribution */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="kt-card rounded-2xl p-5 lg:col-span-8">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
                WINDOW FUNCTION #1 · RANK() &amp; DENSE_RANK()
              </span>
              <h3 className="mt-1 font-display text-base font-bold text-purple-950">
                Facility Unclaimed Caseload Ranking (VW_FACILITY_SUMMARY)
              </h3>
            </div>
          </div>
          <div className="h-72">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data?.facilityRanking || []} layout="vertical" margin={{ left: 20, right: 20 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="#ede9fe" />
                <XAxis type="number" tick={{ fontSize: 11 }} />
                <YAxis dataKey="facilityName" type="category" width={175} tick={{ fontSize: 11 }} />
                <Tooltip />
                <Legend />
                <Bar dataKey="unclaimedCases" name="Unclaimed" fill="#7c3aed" radius={[0, 6, 6, 0]} />
                <Bar dataKey="claimedCases" name="Claimed" fill="#10b981" radius={[0, 6, 6, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="kt-card rounded-2xl p-5 lg:col-span-4 flex flex-col justify-between">
          <div>
            <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
              DEMOGRAPHIC BREAKDOWN
            </span>
            <h3 className="mt-1 font-display text-base font-bold text-purple-950">
              Gender &amp; Identifying Marks
            </h3>
          </div>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={data?.genderDistribution || []}
                  dataKey="count"
                  nameKey="gender"
                  cx="50%"
                  cy="50%"
                  innerRadius={45}
                  outerRadius={76}
                  paddingAngle={3}
                >
                  {(data?.genderDistribution || []).map((_, idx) => (
                    <Cell key={idx} fill={PURPLE_PALETTE[idx % PURPLE_PALETTE.length]} />
                  ))}
                </Pie>
                <Tooltip />
                <Legend wrapperStyle={{ fontSize: '11px' }} />
              </PieChart>
            </ResponsiveContainer>
          </div>
          <div className="grid grid-cols-3 gap-2 pt-2 text-center text-xs">
            {(data?.marksBreakdown || []).map((m) => (
              <div key={m.type} className="rounded-xl bg-purple-50 p-2 border border-purple-100">
                <div className="font-display text-base font-extrabold text-purple-900">{m.count}</div>
                <div className="text-[10px] font-bold text-purple-600">{m.type}</div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Analytics 02 & 03: Cumulative Running Total + Daily LAG/LEAD */}
      <div className="grid gap-6 lg:grid-cols-2">
        <div className="kt-card rounded-2xl p-5">
          <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
            WINDOW FUNCTION #2 · SUM() OVER (UNBOUNDED PRECEDING)
          </span>
          <h3 className="mt-1 font-display text-base font-bold text-purple-950">
            Cumulative Case Registrations by Capture Date
          </h3>
          <div className="mt-4 h-64">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={data?.runningTotal || []}>
                <defs>
                  <linearGradient id="purpleFill" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#7c3aed" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#7c3aed" stopOpacity={0.03} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#ede9fe" />
                <XAxis dataKey="captureDay" tick={{ fontSize: 10 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Area
                  type="monotone"
                  dataKey="runningTotal"
                  name="Cumulative Total"
                  stroke="#6d28d9"
                  strokeWidth={2.5}
                  fill="url(#purpleFill)"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="kt-card rounded-2xl p-5">
          <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
            WINDOW FUNCTION #3 · LAG() &amp; LEAD()
          </span>
          <h3 className="mt-1 font-display text-base font-bold text-purple-950">
            Daily Capture Volume &amp; Day-over-Day Change
          </h3>
          <div className="mt-4 h-64">
            <ResponsiveContainer width="100%" height="100%">
              <ComposedChart data={(data?.dailyLagLead || []).slice(-20)}>
                <CartesianGrid strokeDasharray="3 3" stroke="#ede9fe" />
                <XAxis dataKey="captureDay" tick={{ fontSize: 10 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Legend />
                <Bar dataKey="registered" name="Registered" fill="#8b5cf6" radius={[4, 4, 0, 0]} />
                <Line type="monotone" dataKey="changeFromPrevious" name="Delta vs Prev Day" stroke="#db2777" strokeWidth={2} />
              </ComposedChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Analytics 05 (NTILE 4) + Admission Year Trend */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="kt-card rounded-2xl p-5 lg:col-span-5 space-y-4">
          <div>
            <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
              WINDOW FUNCTION #5 · NTILE(4) OVER (ORDER BY AGE_MIN)
            </span>
            <h3 className="mt-1 font-display text-base font-bold text-purple-950">
              Age Quartile Distribution (Known Ages)
            </h3>
            <p className="text-xs text-slate-500">
              Splits persons with recorded age into 4 equal quartiles to guide forensic examination workflows.
            </p>
          </div>
          <div className="grid grid-cols-2 gap-3">
            {(data?.ageQuartiles || []).map((q) => (
              <div key={q.ageGroup} className="rounded-2xl border border-purple-100 bg-purple-50/50 p-4">
                <div className="text-[11px] font-bold uppercase text-purple-700">Quartile {q.ageGroup}</div>
                <div className="mt-1 font-display text-2xl font-extrabold text-purple-950">
                  {q.youngest}–{q.oldest} <span className="text-xs font-semibold text-slate-500">yrs</span>
                </div>
                <div className="mt-1 text-xs font-semibold text-slate-600">{q.persons} persons</div>
              </div>
            ))}
          </div>
        </div>

        <div className="kt-card rounded-2xl p-5 lg:col-span-7">
          <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
            HISTORICAL INTAKE DISTRIBUTION
          </span>
          <h3 className="mt-1 font-display text-base font-bold text-purple-950">
            Forensic Cases by Admission Year (2005–2026)
          </h3>
          <div className="mt-4 h-60">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data?.admissionYears || []}>
                <CartesianGrid strokeDasharray="3 3" stroke="#ede9fe" />
                <XAxis dataKey="year" tick={{ fontSize: 10 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Bar dataKey="cases" name="Cases" fill="#6d28d9" radius={[5, 5, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Analytics 04: ROW_NUMBER() Top 3 Places per State */}
      <div className="kt-card overflow-hidden rounded-2xl">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-purple-100 bg-purple-50/50 px-5 py-4">
          <div>
            <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
              WINDOW FUNCTION #4 · ROW_NUMBER() OVER (PARTITION BY STATE_NAME)
            </span>
            <h3 className="mt-1 font-display text-base font-bold text-purple-950">
              Top 3 High-Incidence Locations per State
            </h3>
          </div>
          <select
            value={selectedState}
            onChange={(e) => setSelectedState(e.target.value)}
            className="rounded-xl border border-purple-200 bg-white px-3 py-2 text-xs font-semibold text-purple-900 outline-none"
          >
            <option value="ALL">Top 18 Overall Across States</option>
            {uniqueStates.map((st) => (
              <option key={st} value={st}>{st}</option>
            ))}
          </select>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
              <tr>
                <th className="px-4 py-3">State</th>
                <th className="px-4 py-3">Municipality / Forensic Zone</th>
                <th className="px-4 py-3">In-State Rank</th>
                <th className="px-4 py-3 text-right">Cases</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-purple-50">
              {filteredPlaces.map((p, idx) => (
                <tr key={idx} className="hover:bg-purple-50/35">
                  <td className="px-4 py-2.5 font-bold text-purple-950">{p.stateName}</td>
                  <td className="px-4 py-2.5 flex items-center gap-1.5 text-slate-700">
                    <MapPin className="h-3.5 w-3.5 text-purple-500" />
                    {p.municipality}
                  </td>
                  <td className="px-4 py-2.5">
                    <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
                      #{p.placeRank} in state
                    </span>
                  </td>
                  <td className="px-4 py-2.5 text-right font-mono font-bold text-purple-900">{p.cases}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

function StatTile({ label, value, sub, icon: Icon }) {
  return (
    <div className="kt-card rounded-2xl p-4 space-y-2">
      <div className="flex items-center justify-between">
        <span className="text-[11px] font-semibold text-slate-500">{label}</span>
        <div className="rounded-lg bg-purple-100 p-1.5 text-purple-700">
          <Icon className="h-4 w-4" />
        </div>
      </div>
      <div className="font-display text-2xl font-extrabold text-purple-950">{value}</div>
      <div className="text-[11px] text-slate-400">{sub}</div>
    </div>
  );
}

export default function AnalyticsPage() {
  return (
    <ProtectedGate
      allowedRoles={['admin', 'owner', 'auditor']}
      title="KinTrace Analytics Dashboard"
      subtitle="Live Oracle Phase V Window-Function Analytics & Operational Intelligence"
    >
      <AnalyticsContent />
    </ProtectedGate>
  );
}
