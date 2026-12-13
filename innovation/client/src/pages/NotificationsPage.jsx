import React, { useState, useEffect, useCallback } from 'react';
import {
  Bell,
  Send,
  Clock,
  CheckCircle2,
  XCircle,
  AlertTriangle,
  RefreshCw,
  Zap,
  ShieldAlert,
} from 'lucide-react';
import ProtectedGate from '../components/ProtectedGate';
import { apiFetch, formatDateTime, formatNumber } from '../lib/api';
import { useAuth } from '../context/AuthContext';

function NotificationsContent() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [running, setRunning] = useState(false);
  const [dispatchMode, setDispatchMode] = useState(true);
  const [singleCaseId, setSingleCaseId] = useState('');
  const [banner, setBanner] = useState(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      const q = statusFilter ? `?status=${statusFilter}` : '';
      const res = await apiFetch(`/api/notifications${q}`);
      setData(res);
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const handleGenerate = async (targetCaseId = null) => {
    setRunning(true);
    setBanner(null);
    try {
      const res = await apiFetch('/api/notifications/generate', {
        method: 'POST',
        body: {
          caseId: targetCaseId || (singleCaseId ? Number(singleCaseId) : null),
          dispatch: dispatchMode,
        },
      });
      setBanner({ type: 'success', message: res.message });
      loadData();
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    } finally {
      setRunning(false);
    }
  };

  const s = data?.summary;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-6">
      {/* Header */}
      <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
        <div>
          <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
            Phase V Automated Family Outreach · PKG_KINTRACE_NOTIFY
          </span>
          <h1 className="mt-1 font-display text-3xl font-extrabold text-purple-950">
            Notifications &amp; 24-Hour Overdue Queue
          </h1>
          <p className="mt-1 text-sm text-slate-600">
            Monitors <code className="font-mono text-purple-800">VW_UNCLAIMED_OVER_24H</code> and executes{' '}
            <code className="font-mono text-purple-800">BULK COLLECT</code> /{' '}
            <code className="font-mono text-purple-800">FORALL</code> SMS notifications for unclaimed cases.
          </p>
        </div>

        <button
          onClick={loadData}
          className="inline-flex items-center gap-2 self-start rounded-xl border border-purple-200 bg-white px-4 py-2.5 text-xs font-bold text-purple-800 hover:bg-purple-50"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          Refresh Live Queue
        </button>
      </div>

      {/* KPI Strip */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
        <KpiCard label="Unclaimed > 24h" value={formatNumber(s?.overdueCasesOver24h)} icon={Clock} accent="text-purple-700 bg-purple-100" />
        <KpiCard label="Total Notifications" value={formatNumber(s?.total)} icon={Bell} accent="text-violet-700 bg-violet-100" />
        <KpiCard label="Pending Dispatch" value={formatNumber(s?.pending)} icon={AlertTriangle} accent="text-amber-700 bg-amber-100" />
        <KpiCard label="Sent (Simulated SMS)" value={formatNumber(s?.sent)} icon={CheckCircle2} accent="text-emerald-700 bg-emerald-100" />
        <KpiCard label="Cancelled on Claim" value={formatNumber(s?.cancelled)} icon={XCircle} accent="text-slate-700 bg-slate-100" />
      </div>

      {banner && (
        <div
          className={`rounded-2xl border p-4 text-xs font-semibold ${
            banner.type === 'success'
              ? 'border-emerald-200 bg-emerald-50 text-emerald-900'
              : 'border-rose-200 bg-rose-50 text-rose-900'
          }`}
        >
          {banner.message}
        </div>
      )}

      {/* Batch Engine Runner */}
      <div className="kt-card rounded-2xl p-6">
        <div className="flex flex-col gap-4 lg:flex-row lg:items-center lg:justify-between">
          <div className="space-y-1">
            <div className="flex items-center gap-2">
              <Zap className="h-5 w-5 text-purple-700" />
              <h2 className="font-display text-lg font-bold text-purple-950">
                Oracle Bulk Notification Engine (PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS)
              </h2>
            </div>
            <p className="text-xs text-slate-600">
              Creates SMS alerts for every registered relative of unclaimed cases older than 24 hours (with ≥3 relatives)
              using explicit cursor + <code className="font-mono text-purple-700">BULK COLLECT LIMIT 500</code> +{' '}
              <code className="font-mono text-purple-700">FORALL</code>.
            </p>
          </div>

          {user?.role === 'owner' ? (
            <div className="flex flex-wrap items-center gap-3">
              <input
                type="number"
                value={singleCaseId}
                onChange={(e) => setSingleCaseId(e.target.value)}
                placeholder="Case # (blank = all)"
                className="w-40 rounded-xl border border-purple-200 bg-purple-50/40 px-3 py-2 text-xs font-mono outline-none focus:border-purple-600"
              />
              <label className="flex items-center gap-2 text-xs font-semibold text-slate-700 cursor-pointer">
                <input
                  type="checkbox"
                  checked={dispatchMode}
                  onChange={(e) => setDispatchMode(e.target.checked)}
                  className="rounded border-purple-300 text-purple-700 focus:ring-purple-500"
                />
                Dispatch immediately (p_dispatch = 'Y')
              </label>
              <button
                onClick={() => handleGenerate()}
                disabled={running}
                className="inline-flex items-center gap-2 rounded-xl bg-purple-700 px-5 py-2.5 text-xs font-bold text-white shadow-sm hover:bg-purple-800 disabled:opacity-50"
              >
                <Send className="h-3.5 w-3.5" />
                {running ? 'Running PL/SQL Batch...' : singleCaseId ? `Notify Case #${singleCaseId}` : 'Run Batch Engine'}
              </button>
            </div>
          ) : (
            <div className="flex items-center gap-2 rounded-xl border border-purple-200 bg-purple-50 px-4 py-2.5 text-xs font-semibold text-purple-900">
              <ShieldAlert className="h-4 w-4 text-purple-700" />
              <span>Switch to Database Supervisor (UMWARIWASE_ADMIN) to run batch notification generation.</span>
            </div>
          )}
        </div>
      </div>

      {/* Overdue Queue (VW_UNCLAIMED_OVER_24H) */}
      <div className="kt-card overflow-hidden rounded-2xl">
        <div className="flex items-center justify-between border-b border-purple-100 bg-purple-50/50 px-5 py-4">
          <div>
            <h3 className="font-display text-base font-bold text-purple-950">
              Overdue Unclaimed Cases Queue (VW_UNCLAIMED_OVER_24H — top 30 oldest)
            </h3>
            <p className="text-xs text-slate-500">
              Read-only Oracle work view feeding the 24-hour notification policy
            </p>
          </div>
          <span className="rounded-full bg-purple-100 px-3 py-1 text-xs font-bold text-purple-800">
            {formatNumber(s?.overdueCasesOver24h)} total overdue
          </span>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-purple-50/60 text-[11px] font-bold uppercase tracking-wider text-purple-900">
              <tr>
                <th className="px-4 py-3">Case #</th>
                <th className="px-4 py-3">Deceased Person</th>
                <th className="px-4 py-3">Holding Facility</th>
                <th className="px-4 py-3">Registered At</th>
                <th className="px-4 py-3">Hours Unclaimed</th>
                <th className="px-4 py-3">Relatives</th>
                {user?.role === 'owner' && <th className="px-4 py-3 text-right">Single-Case Alert</th>}
              </tr>
            </thead>
            <tbody className="divide-y divide-purple-50">
              {(data?.overdueQueue || []).map((item) => (
                <tr key={item.caseId} className="hover:bg-purple-50/35">
                  <td className="px-4 py-3 font-mono font-bold text-purple-900">#{item.caseId}</td>
                  <td className="px-4 py-3 font-bold text-slate-900">{item.fullName}</td>
                  <td className="px-4 py-3 text-slate-700">{item.facilityName}</td>
                  <td className="px-4 py-3 text-slate-500">{formatDateTime(item.registeredAt)}</td>
                  <td className="px-4 py-3 font-mono font-bold text-amber-700">
                    {formatNumber(Math.round(item.hoursUnclaimed || 0))}h
                  </td>
                  <td className="px-4 py-3">
                    <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[11px] font-bold text-purple-800">
                      {item.relativesRegistered} relatives
                    </span>
                  </td>
                  {user?.role === 'owner' && (
                    <td className="px-4 py-3 text-right">
                      <button
                        disabled={running}
                        onClick={() => handleGenerate(item.caseId)}
                        className="rounded-lg bg-purple-50 border border-purple-200 px-3 py-1 text-[11px] font-bold text-purple-800 hover:bg-purple-700 hover:text-white transition"
                      >
                        Notify Case
                      </button>
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Notification Dispatch Log */}
      <div className="kt-card overflow-hidden rounded-2xl">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-purple-100 bg-purple-50/50 px-5 py-4">
          <div>
            <h3 className="font-display text-base font-bold text-purple-950">
              Notification Dispatch Log (NOTIFICATION Table)
            </h3>
            <p className="text-xs text-slate-500">Latest 50 outbound family notifications recorded in Oracle</p>
          </div>
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            className="rounded-xl border border-purple-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 outline-none"
          >
            <option value="">All Statuses</option>
            <option value="PENDING">PENDING</option>
            <option value="SENT">SENT</option>
            <option value="CANCELLED">CANCELLED</option>
            <option value="FAILED">FAILED</option>
          </select>
        </div>

        {(data?.notifications || []).length === 0 ? (
          <div className="p-10 text-center text-xs text-slate-500 space-y-2">
            <Bell className="mx-auto h-8 w-8 text-purple-300" />
            <p className="font-semibold text-slate-700">No notification rows recorded in NOTIFICATION yet.</p>
            <p>
              Select a single overdue case above (as Database Supervisor) to test{' '}
              <code className="font-mono text-purple-700">PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS</code> live!
            </p>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/60 text-[11px] font-bold uppercase tracking-wider text-purple-900">
                <tr>
                  <th className="px-4 py-3">ID / Case</th>
                  <th className="px-4 py-3">Recipient</th>
                  <th className="px-4 py-3">Message</th>
                  <th className="px-4 py-3">Channel</th>
                  <th className="px-4 py-3">Status</th>
                  <th className="px-4 py-3">Timestamps</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {data.notifications.map((n) => (
                  <tr key={n.notificationId} className="hover:bg-purple-50/35">
                    <td className="px-4 py-3 font-mono">
                      <div className="font-bold text-purple-900">#{n.notificationId}</div>
                      <div className="text-[11px] text-slate-400">Case #{n.caseId}</div>
                    </td>
                    <td className="px-4 py-3">
                      <div className="font-bold text-slate-900">{n.relativeName || 'Registered Relative'}</div>
                      <div className="font-mono text-[11px] text-slate-500">{n.recipient}</div>
                    </td>
                    <td className="px-4 py-3 max-w-md text-slate-700">{n.messageText}</td>
                    <td className="px-4 py-3 font-bold text-purple-700">{n.channel}</td>
                    <td className="px-4 py-3">
                      <span
                        className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                          n.status === 'SENT'
                            ? 'bg-emerald-100 text-emerald-800'
                            : n.status === 'PENDING'
                            ? 'bg-amber-100 text-amber-800'
                            : 'bg-slate-200 text-slate-700'
                        }`}
                      >
                        {n.status}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-[11px] text-slate-500">
                      <div>Sched: {formatDateTime(n.scheduledAt)}</div>
                      {n.sentAt && <div className="text-emerald-700">Sent: {formatDateTime(n.sentAt)}</div>}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

function KpiCard({ label, value, icon: Icon, accent }) {
  return (
    <div className="kt-card rounded-2xl p-4 flex items-center gap-3.5">
      <div className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl ${accent}`}>
        <Icon className="h-5 w-5" />
      </div>
      <div>
        <div className="text-[11px] font-semibold text-slate-500">{label}</div>
        <div className="font-display text-2xl font-extrabold text-purple-950">{value}</div>
      </div>
    </div>
  );
}

export default function NotificationsPage() {
  return (
    <ProtectedGate
      allowedRoles={['admin', 'owner', 'auditor']}
      title="Notifications & 24-Hour Outreach"
      subtitle="Automated family notifications via PKG_KINTRACE_NOTIFY and VW_UNCLAIMED_OVER_24H"
    >
      <NotificationsContent />
    </ProtectedGate>
  );
}
