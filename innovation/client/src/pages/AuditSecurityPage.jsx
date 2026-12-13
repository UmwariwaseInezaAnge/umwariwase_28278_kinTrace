import React, { useState, useEffect, useCallback } from 'react';
import {
  ShieldCheck,
  ShieldAlert,
  Search,
  CheckCircle2,
  XCircle,
  Users,
  Lock,
  RefreshCw,
  Bug,
} from 'lucide-react';
import {
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
  Tooltip,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  CartesianGrid,
  Legend,
} from 'recharts';
import ProtectedGate from '../components/ProtectedGate';
import { apiFetch, formatDateTime, formatNumber } from '../lib/api';

const PIE_COLORS = { ALLOWED: '#10b981', DENIED: '#e11d48' };

function AuditSecurityContent() {
  const [overview, setOverview] = useState(null);
  const [rbac, setRbac] = useState(null);
  const [loading, setLoading] = useState(true);

  // SP_SEARCH_AUDIT live search state
  const [searchUser, setSearchUser] = useState('UMWARIWASE_ADMIN');
  const [searchResult, setSearchResult] = useState('');
  const [sortCol, setSortCol] = useState('ACTION_TIME');
  const [searchOut, setSearchOut] = useState(null);
  const [searchErr, setSearchErr] = useState(null);
  const [searching, setSearching] = useState(false);

  const loadAll = useCallback(async () => {
    setLoading(true);
    try {
      const [ov, rb] = await Promise.all([
        apiFetch('/api/audit/overview'),
        apiFetch('/api/audit/rbac'),
      ]);
      setOverview(ov);
      setRbac(rb);
      if (ov.availableDbUsers?.length > 0 && !ov.availableDbUsers.includes(searchUser)) {
        setSearchUser(ov.availableDbUsers[0]);
      }
    } catch (err) {
      setSearchErr({ code: err.code, message: err.message });
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const runSafeSearch = async (overrideSort = null) => {
    setSearching(true);
    setSearchErr(null);
    try {
      const params = new URLSearchParams({
        dbUser: searchUser,
        sortColumn: overrideSort ?? sortCol,
        ...(searchResult ? { result: searchResult } : {}),
      });
      const res = await apiFetch(`/api/audit/search?${params}`);
      setSearchOut(res);
    } catch (err) {
      setSearchOut(null);
      setSearchErr({ code: err.code || 'ORA-20105', message: err.message });
    } finally {
      setSearching(false);
    }
  };

  const k = overview?.kpis;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-6">
      {/* Header */}
      <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
        <div>
          <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
            Phase VI Autonomous Auditing · Connected via Least-Privilege KT_AUDITOR Pool
          </span>
          <h1 className="mt-1 font-display text-3xl font-extrabold text-purple-950">
            Audit &amp; Security Monitoring
          </h1>
          <p className="mt-1 text-sm text-slate-600">
            Live telemetry from Oracle <code className="font-mono text-purple-800">AUDIT_LOG</code>,{' '}
            <code className="font-mono text-purple-800">VW_AUDIT_SUMMARY</code>, and SQL-injection-protected{' '}
            <code className="font-mono text-purple-800">SP_SEARCH_AUDIT</code>.
          </p>
        </div>

        <button
          onClick={loadAll}
          className="inline-flex items-center gap-2 self-start rounded-xl border border-purple-200 bg-white px-4 py-2.5 text-xs font-bold text-purple-800 hover:bg-purple-50"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          Refresh Audit Feed
        </button>
      </div>

      {/* KPIs */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <MetricCard label="Total Audited Attempts" value={formatNumber(k?.totalAttempts)} icon={ShieldCheck} color="bg-purple-100 text-purple-700" />
        <MetricCard label="Allowed Operations" value={formatNumber(k?.allowedAttempts)} icon={CheckCircle2} color="bg-emerald-100 text-emerald-700" />
        <MetricCard label="Denied & Rolled Back" value={formatNumber(k?.deniedAttempts)} icon={XCircle} color="bg-rose-100 text-rose-700" />
        <MetricCard label="Audited DB Accounts" value={formatNumber(k?.distinctUsers)} icon={Users} color="bg-violet-100 text-violet-700" />
      </div>

      {/* Charts Row */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="kt-card rounded-2xl p-5 lg:col-span-4">
          <h3 className="font-display text-base font-bold text-purple-950">Allowed vs. Denied Split</h3>
          <p className="text-xs text-slate-500">Logged via PRAGMA AUTONOMOUS_TRANSACTION</p>
          <div className="mt-4 h-60">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={overview?.resultSplit || []}
                  dataKey="count"
                  nameKey="result"
                  cx="50%"
                  cy="50%"
                  innerRadius={52}
                  outerRadius={82}
                  paddingAngle={4}
                >
                  {(overview?.resultSplit || []).map((entry) => (
                    <Cell key={entry.result} fill={PIE_COLORS[entry.result] || '#7c3aed'} />
                  ))}
                </Pie>
                <Tooltip />
                <Legend />
              </PieChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="kt-card rounded-2xl p-5 lg:col-span-8">
          <h3 className="font-display text-base font-bold text-purple-950">Audited Attempts by Database User</h3>
          <p className="text-xs text-slate-500">Breakdown of ALLOWED vs. DENIED actions per Oracle SESSION_USER</p>
          <div className="mt-4 h-60">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={overview?.perUser || []}>
                <CartesianGrid strokeDasharray="3 3" stroke="#ede9fe" />
                <XAxis dataKey="dbUser" tick={{ fontSize: 11 }} />
                <YAxis allowDecimals={false} tick={{ fontSize: 11 }} />
                <Tooltip />
                <Legend />
                <Bar dataKey="allowedAttempts" name="Allowed" fill="#7c3aed" radius={[6, 6, 0, 0]} />
                <Bar dataKey="deniedAttempts" name="Denied" fill="#e11d48" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* SP_SEARCH_AUDIT Interactive Search + SQL Injection Guard Demonstration */}
      <div className="kt-card rounded-2xl p-6 space-y-4">
        <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
          <div>
            <div className="flex items-center gap-2">
              <Lock className="h-5 w-5 text-purple-700" />
              <h2 className="font-display text-lg font-bold text-purple-950">
                SQL-Injection-Safe Audit Search (SP_SEARCH_AUDIT via SYS_REFCURSOR)
              </h2>
            </div>
            <p className="text-xs text-slate-500">
              Uses bind variables for values + fixed allowlist + <code className="font-mono text-purple-700">DBMS_ASSERT.SIMPLE_SQL_NAME</code> for dynamic ORDER BY.
            </p>
          </div>
          <button
            onClick={() => runSafeSearch('ACTION_TIME; DROP TABLE x--')}
            disabled={searching}
            className="inline-flex items-center gap-1.5 self-start rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2 text-xs font-bold text-rose-800 hover:bg-rose-100"
          >
            <Bug className="h-3.5 w-3.5" />
            Test SQL Injection Block (ORA-20105)
          </button>
        </div>

        <div className="grid gap-3 sm:grid-cols-4 text-xs">
          <div>
            <label className="mb-1 block font-bold text-slate-700">DB User (p_db_user)</label>
            <select
              value={searchUser}
              onChange={(e) => setSearchUser(e.target.value)}
              className="w-full rounded-xl border border-purple-200 bg-purple-50/40 px-3 py-2 font-mono outline-none"
            >
              {(overview?.availableDbUsers || ['UMWARIWASE_ADMIN', 'KT_EMPLOYEE1', 'SYSTEM']).map((u) => (
                <option key={u} value={u}>{u}</option>
              ))}
            </select>
          </div>
          <div>
            <label className="mb-1 block font-bold text-slate-700">Result Filter (p_result)</label>
            <select
              value={searchResult}
              onChange={(e) => setSearchResult(e.target.value)}
              className="w-full rounded-xl border border-purple-200 bg-purple-50/40 px-3 py-2 outline-none"
            >
              <option value="">All (NULL)</option>
              <option value="ALLOWED">ALLOWED</option>
              <option value="DENIED">DENIED</option>
            </select>
          </div>
          <div>
            <label className="mb-1 block font-bold text-slate-700">Sort Column (Allowlisted)</label>
            <select
              value={sortCol}
              onChange={(e) => setSortCol(e.target.value)}
              className="w-full rounded-xl border border-purple-200 bg-purple-50/40 px-3 py-2 font-mono outline-none"
            >
              {['ACTION_TIME', 'DB_USER', 'TABLE_NAME', 'OPERATION', 'RESULT'].map((c) => (
                <option key={c} value={c}>{c}</option>
              ))}
            </select>
          </div>
          <div className="flex items-end">
            <button
              onClick={() => runSafeSearch()}
              disabled={searching}
              className="inline-flex w-full items-center justify-center gap-2 rounded-xl bg-purple-700 px-4 py-2.5 font-bold text-white hover:bg-purple-800 disabled:opacity-50"
            >
              <Search className="h-3.5 w-3.5" />
              {searching ? 'Executing...' : 'Run SP_SEARCH_AUDIT'}
            </button>
          </div>
        </div>

        {searchErr && (
          <div className="flex items-start gap-2.5 rounded-xl border border-rose-200 bg-rose-50 p-4 text-xs text-rose-900">
            <ShieldAlert className="h-4 w-4 shrink-0 text-rose-600 mt-0.5" />
            <div>
              <div className="font-bold">Oracle Protection Triggered ({searchErr.code})</div>
              <div className="mt-0.5">{searchErr.message}</div>
            </div>
          </div>
        )}

        {searchOut && (
          <div className="overflow-hidden rounded-xl border border-purple-100">
            <div className="bg-purple-50/70 px-4 py-2 text-[11px] font-bold text-purple-900 flex justify-between">
              <span>{searchOut.procedure} returned {searchOut.count} row(s) via SYS_REFCURSOR</span>
              <span>Oracle User: {searchOut.executedAsOracleUser} · ORDER BY {searchOut.sortColumn}</span>
            </div>
            <div className="max-h-64 overflow-y-auto">
              <table className="w-full text-left text-xs">
                <thead className="bg-white text-[11px] font-bold uppercase text-slate-500 border-b border-purple-100">
                  <tr>
                    <th className="px-3 py-2">ID</th>
                    <th className="px-3 py-2">User</th>
                    <th className="px-3 py-2">Table</th>
                    <th className="px-3 py-2">Op</th>
                    <th className="px-3 py-2">Result</th>
                    <th className="px-3 py-2">Reason</th>
                    <th className="px-3 py-2">Time</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-purple-50">
                  {searchOut.rows.map((r) => (
                    <tr key={r.auditId}>
                      <td className="px-3 py-2 font-mono">#{r.auditId}</td>
                      <td className="px-3 py-2 font-mono font-bold text-purple-900">{r.dbUser}</td>
                      <td className="px-3 py-2 font-mono">{r.tableName}</td>
                      <td className="px-3 py-2">{r.operation}</td>
                      <td className="px-3 py-2">
                        <span className={`rounded-full px-2 py-0.5 text-[10px] font-bold ${r.result === 'ALLOWED' ? 'bg-emerald-100 text-emerald-800' : 'bg-rose-100 text-rose-800'}`}>
                          {r.result}
                        </span>
                      </td>
                      <td className="px-3 py-2 text-slate-600">{r.reason}</td>
                      <td className="px-3 py-2 text-slate-500">{formatDateTime(r.actionTime)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>

      {/* Live AUDIT_LOG Table */}
      <div className="kt-card overflow-hidden rounded-2xl">
        <div className="border-b border-purple-100 bg-purple-50/50 px-5 py-4">
          <h3 className="font-display text-base font-bold text-purple-950">
            Real-Time Oracle Audit Log (AUDIT_LOG — Latest 50 Events)
          </h3>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
              <tr>
                <th className="px-4 py-3">Audit #</th>
                <th className="px-4 py-3">DB User / Host</th>
                <th className="px-4 py-3">Table &amp; Op</th>
                <th className="px-4 py-3">Result</th>
                <th className="px-4 py-3">Reason</th>
                <th className="px-4 py-3">Rows</th>
                <th className="px-4 py-3">Rule Date / Time</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-purple-50">
              {(overview?.latestLogs || []).map((row) => (
                <tr key={row.auditId} className="hover:bg-purple-50/35">
                  <td className="px-4 py-3 font-mono font-bold text-purple-900">#{row.auditId}</td>
                  <td className="px-4 py-3">
                    <div className="font-mono font-bold text-slate-900">{row.dbUser}</div>
                    <div className="text-[11px] text-slate-400">{row.osUser || '—'} · {row.host || '—'}</div>
                  </td>
                  <td className="px-4 py-3">
                    <span className="font-mono font-semibold text-purple-900">{row.tableName}</span>
                    <span className="ml-1.5 rounded bg-purple-100 px-1.5 py-0.5 text-[10px] font-bold text-purple-800">
                      {row.operation}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    <span
                      className={`inline-flex rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                        row.result === 'ALLOWED' ? 'bg-emerald-100 text-emerald-800' : 'bg-rose-100 text-rose-800'
                      }`}
                    >
                      {row.result}
                    </span>
                  </td>
                  <td className="px-4 py-3 text-slate-700 max-w-xs">{row.reason}</td>
                  <td className="px-4 py-3 font-mono font-bold text-slate-700">
                    {row.rowsAffected !== null && row.rowsAffected !== undefined ? row.rowsAffected : '—'}
                  </td>
                  <td className="px-4 py-3 text-[11px] text-slate-500">
                    <div className="font-mono text-purple-800">{row.ruleDate}</div>
                    <div>{formatDateTime(row.actionTime)}</div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* RBAC Least-Privilege Matrix */}
      {rbac && (
        <div className="grid gap-6 lg:grid-cols-12">
          <div className="kt-card overflow-hidden rounded-2xl lg:col-span-5">
            <div className="border-b border-purple-100 bg-purple-50/50 px-5 py-4">
              <h3 className="font-display text-base font-bold text-purple-950">Oracle Database Users (DBA_USERS)</h3>
            </div>
            <div className="divide-y divide-purple-50 p-4 space-y-2">
              {rbac.users.map((u) => (
                <div key={u.username} className="pt-2 first:pt-0 flex items-center justify-between text-xs">
                  <div>
                    <div className="font-mono font-bold text-purple-950">{u.username}</div>
                    <div className="text-[11px] text-slate-500">Roles: {u.grantedRoles}</div>
                  </div>
                  <span className="rounded-full bg-emerald-100 px-2.5 py-0.5 text-[10px] font-bold text-emerald-800">
                    {u.accountStatus}
                  </span>
                </div>
              ))}
            </div>
          </div>

          <div className="kt-card overflow-hidden rounded-2xl lg:col-span-7">
            <div className="border-b border-purple-100 bg-purple-50/50 px-5 py-4">
              <h3 className="font-display text-base font-bold text-purple-950">Least-Privilege Object Grants (USER_TAB_PRIVS_MADE)</h3>
            </div>
            <div className="max-h-72 overflow-y-auto">
              <table className="w-full text-left text-xs">
                <thead className="bg-purple-50/70 text-[11px] font-bold uppercase text-purple-900">
                  <tr>
                    <th className="px-4 py-2.5">Role</th>
                    <th className="px-4 py-2.5">Object</th>
                    <th className="px-4 py-2.5">Privileges</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-purple-50">
                  {rbac.grants.map((g, i) => (
                    <tr key={i}>
                      <td className="px-4 py-2 font-mono font-bold text-purple-900">{g.role}</td>
                      <td className="px-4 py-2 font-mono text-slate-700">{g.objectName}</td>
                      <td className="px-4 py-2 text-slate-600">{g.privileges}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

function MetricCard({ label, value, icon: Icon, color }) {
  return (
    <div className="kt-card rounded-2xl p-4 flex items-center gap-3.5">
      <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl ${color}`}>
        <Icon className="h-5 w-5" />
      </div>
      <div>
        <div className="text-[11px] font-semibold text-slate-500">{label}</div>
        <div className="font-display text-2xl font-extrabold text-purple-950">{value}</div>
      </div>
    </div>
  );
}

export default function AuditSecurityPage() {
  return (
    <ProtectedGate
      allowedRoles={['auditor', 'owner']}
      title="Audit & Security Monitoring"
      subtitle="Live Oracle AUDIT_LOG, VW_AUDIT_SUMMARY, SP_SEARCH_AUDIT, and Phase VI RBAC"
    >
      <AuditSecurityContent />
    </ProtectedGate>
  );
}
