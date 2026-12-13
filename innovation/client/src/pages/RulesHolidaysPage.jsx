import React, { useState, useEffect, useCallback } from 'react';
import {
  CalendarClock,
  CalendarDays,
  CheckCircle2,
  XCircle,
  Plus,
  Trash2,
  ShieldCheck,
  Cpu,
  Search,
} from 'lucide-react';
import ProtectedGate from '../components/ProtectedGate';
import { apiFetch } from '../lib/api';
import { useAuth } from '../context/AuthContext';

function RulesHolidaysContent() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [testDate, setTestDate] = useState('2026-12-25');
  const [testResult, setTestResult] = useState(null);
  const [newHoliday, setNewHoliday] = useState({ holidayDate: '', holidayName: '' });
  const [banner, setBanner] = useState(null);

  const loadData = useCallback(async () => {
    try {
      const res = await apiFetch('/api/rules');
      setData(res);
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    }
  }, []);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const checkDate = async (d) => {
    const target = d || testDate;
    if (!target) return;
    try {
      const res = await apiFetch(`/api/rules/check-date?date=${encodeURIComponent(target)}`);
      setTestResult(res);
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    }
  };

  useEffect(() => {
    checkDate('2026-12-25');
  }, []);

  const handleAddHoliday = async (e) => {
    e.preventDefault();
    setBanner(null);
    try {
      const res = await apiFetch('/api/rules/holidays', {
        method: 'POST',
        body: newHoliday,
      });
      setBanner({ type: 'success', message: res.message });
      setNewHoliday({ holidayDate: '', holidayName: '' });
      loadData();
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    }
  };

  const handleDeleteHoliday = async (holidayId) => {
    setBanner(null);
    try {
      const res = await apiFetch(`/api/rules/holidays/${holidayId}`, { method: 'DELETE' });
      setBanner({ type: 'success', message: res.message });
      loadData();
    } catch (err) {
      setBanner({ type: 'error', message: err.message });
    }
  };

  const today = data?.today;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-6">
      <div>
        <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
          Phase VI Business Rule Engine · FN_DAY_STATUS &amp; HOLIDAYS
        </span>
        <h1 className="mt-1 font-display text-3xl font-extrabold text-purple-950">
          Operational Rules &amp; Public Holidays
        </h1>
        <p className="mt-1 text-sm text-slate-600">
          Employees cannot INSERT, UPDATE, or DELETE protected operational tables on weekdays (Mon–Fri) or public holidays.
          Enforced inside Oracle 21c XE by 5 statement triggers and 1 compound trigger.
        </p>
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

      {/* Live Status + Interactive Oracle FN_DAY_STATUS Simulator */}
      <div className="grid gap-5 lg:grid-cols-12">
        <div className="kt-purple-banner rounded-3xl p-6 text-white lg:col-span-5 flex flex-col justify-between">
          <div className="space-y-2">
            <div className="inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1 text-[11px] font-bold">
              <CalendarClock className="h-3.5 w-3.5" />
              <span>Live Oracle SYSDATE Evaluation</span>
            </div>
            <h2 className="font-display text-3xl font-extrabold">
              {today ? today.status : 'Loading...'}
            </h2>
            <p className="text-sm text-purple-100">
              {today
                ? `${today.dayName}, ${today.date} — ${
                    today.status === 'ALLOWED'
                      ? 'Weekend (not a public holiday). Protected DML operations are permitted and audited.'
                      : today.status === 'HOLIDAY'
                      ? `Public Holiday (${today.holidayName}). Protected DML operations raise ORA-20102.`
                      : 'Weekday (Mon–Fri). Protected DML operations raise ORA-20101.'
                  }`
                : 'Querying Oracle FN_DAY_STATUS()...'}
            </p>
          </div>
          <div className="mt-6 grid grid-cols-2 gap-3 rounded-2xl bg-white/10 p-4 text-xs backdrop-blur">
            <div>
              <div className="text-purple-200">Holidays Loaded</div>
              <div className="mt-0.5 font-display text-xl font-extrabold">{data?.holidays?.length ?? '—'}</div>
            </div>
            <div>
              <div className="text-purple-200">Upcoming 1-Month Window</div>
              <div className="mt-0.5 font-display text-xl font-extrabold">{today?.upcomingHolidayCount ?? '—'}</div>
            </div>
          </div>
        </div>

        {/* Interactive Date Tester */}
        <div className="kt-card rounded-3xl p-6 lg:col-span-7 space-y-4">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="font-display text-lg font-bold text-purple-950">
                Interactive Oracle FN_DAY_STATUS(p_date) Evaluator
              </h3>
              <p className="text-xs text-slate-500">
                Queries Oracle live to verify how the rule evaluates any weekday, weekend, or holiday.
              </p>
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <input
              type="date"
              value={testDate}
              onChange={(e) => setTestDate(e.target.value)}
              className="rounded-xl border border-purple-200 bg-purple-50/40 px-3.5 py-2.5 text-xs font-mono outline-none focus:border-purple-600"
            />
            <button
              onClick={() => checkDate(testDate)}
              className="inline-flex items-center gap-1.5 rounded-xl bg-purple-700 px-4 py-2.5 text-xs font-bold text-white hover:bg-purple-800"
            >
              <Search className="h-3.5 w-3.5" /> Evaluate Date
            </button>
            <div className="flex flex-wrap gap-1.5 ml-auto">
              {[
                { label: 'Sun (Allowed)', date: '2026-12-13' },
                { label: 'Mon (Weekday)', date: '2026-12-14' },
                { label: 'Dec 25 (Holiday)', date: '2026-12-25' },
                { label: 'Dec 26 (Sat Holiday)', date: '2026-12-26' },
              ].map((preset) => (
                <button
                  key={preset.date}
                  onClick={() => {
                    setTestDate(preset.date);
                    checkDate(preset.date);
                  }}
                  className="rounded-full border border-purple-200 bg-purple-50 px-2.5 py-1 text-[11px] font-semibold text-purple-800 hover:bg-purple-100"
                >
                  {preset.label}
                </button>
              ))}
            </div>
          </div>

          {testResult && (
            <div
              className={`rounded-2xl border p-4 text-xs flex items-start gap-3 ${
                testResult.status === 'ALLOWED'
                  ? 'border-emerald-200 bg-emerald-50 text-emerald-900'
                  : 'border-rose-200 bg-rose-50 text-rose-900'
              }`}
            >
              {testResult.status === 'ALLOWED' ? (
                <CheckCircle2 className="h-5 w-5 shrink-0 text-emerald-600 mt-0.5" />
              ) : (
                <XCircle className="h-5 w-5 shrink-0 text-rose-600 mt-0.5" />
              )}
              <div className="space-y-1">
                <div className="font-bold text-sm">
                  {testResult.date} ({testResult.dayName}) → FN_DAY_STATUS = {testResult.status}
                </div>
                <div>
                  {testResult.status === 'HOLIDAY'
                    ? `Blocked by public holiday: ${testResult.holidayName} (raises ORA-20102).`
                    : testResult.status === 'WEEKDAY'
                    ? 'Blocked by Monday–Friday weekday rule (raises ORA-20101).'
                    : 'Permitted weekend day. DML is allowed and logged to AUDIT_LOG.'}
                </div>
                <div className="text-[11px] opacity-80">
                  ADD_MONTHS(date, 1) upcoming holiday count from this date: <strong>{testResult.upcomingHolidayCount}</strong>
                </div>
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Holidays Table & Upcoming View */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="kt-card overflow-hidden rounded-2xl lg:col-span-7">
          <div className="flex items-center justify-between border-b border-purple-100 bg-purple-50/50 px-5 py-4">
            <div className="flex items-center gap-2">
              <CalendarDays className="h-5 w-5 text-purple-700" />
              <div>
                <h3 className="font-display text-base font-bold text-purple-950">Public Holidays Calendar (HOLIDAYS)</h3>
                <p className="text-xs text-slate-500">Checked first by FN_DAY_STATUS before weekday check</p>
              </div>
            </div>
          </div>

          {user?.role === 'owner' && (
            <form
              onSubmit={handleAddHoliday}
              className="flex flex-wrap items-center gap-2 border-b border-purple-100 bg-white px-5 py-3 text-xs"
            >
              <input
                required
                type="date"
                value={newHoliday.holidayDate}
                onChange={(e) => setNewHoliday({ ...newHoliday, holidayDate: e.target.value })}
                className="rounded-xl border border-purple-200 px-3 py-2 font-mono outline-none"
              />
              <input
                required
                value={newHoliday.holidayName}
                onChange={(e) => setNewHoliday({ ...newHoliday, holidayName: e.target.value })}
                placeholder="Holiday name (e.g. Heroes' Day)"
                className="flex-1 min-w-[180px] rounded-xl border border-purple-200 px-3 py-2 outline-none"
              />
              <button
                type="submit"
                className="inline-flex items-center gap-1 rounded-xl bg-purple-700 px-4 py-2 font-bold text-white hover:bg-purple-800"
              >
                <Plus className="h-3.5 w-3.5" /> Add Holiday
              </button>
            </form>
          )}

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
                <tr>
                  <th className="px-4 py-3">Date</th>
                  <th className="px-4 py-3">Day</th>
                  <th className="px-4 py-3">Holiday Name</th>
                  {user?.role === 'owner' && <th className="px-4 py-3 text-right">Action</th>}
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {(data?.holidays || []).map((h) => (
                  <tr key={h.holidayId} className="hover:bg-purple-50/35">
                    <td className="px-4 py-3 font-mono font-bold text-purple-900">{h.holidayDate}</td>
                    <td className="px-4 py-3 text-slate-600">{h.dayName}</td>
                    <td className="px-4 py-3 font-semibold text-slate-900">{h.holidayName}</td>
                    {user?.role === 'owner' && (
                      <td className="px-4 py-3 text-right">
                        <button
                          onClick={() => handleDeleteHoliday(h.holidayId)}
                          className="rounded-lg p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                          title="Remove holiday"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </td>
                    )}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        {/* Upcoming Holidays + Active Triggers */}
        <div className="space-y-6 lg:col-span-5">
          <div className="kt-card rounded-2xl p-5 space-y-3">
            <div className="flex items-center gap-2">
              <ShieldCheck className="h-5 w-5 text-purple-700" />
              <h3 className="font-display text-base font-bold text-purple-950">
                Upcoming Month View (VW_UPCOMING_HOLIDAYS)
              </h3>
            </div>
            {(data?.upcomingHolidays || []).length === 0 ? (
              <p className="text-xs text-slate-500">No holidays within the upcoming month from SYSDATE.</p>
            ) : (
              <div className="space-y-2">
                {data.upcomingHolidays.map((u, idx) => (
                  <div key={idx} className="flex items-center justify-between rounded-xl border border-purple-100 bg-purple-50/50 px-3.5 py-2.5 text-xs">
                    <div>
                      <div className="font-bold text-purple-950">{u.holidayName}</div>
                      <div className="text-[11px] text-slate-500">{u.dayName}</div>
                    </div>
                    <span className="font-mono font-bold text-purple-700">{u.holidayDate}</span>
                  </div>
                ))}
              </div>
            )}
          </div>

          <div className="kt-card rounded-2xl p-5 space-y-3">
            <div className="flex items-center gap-2">
              <Cpu className="h-5 w-5 text-purple-700" />
              <h3 className="font-display text-base font-bold text-purple-950">
                Active Oracle Enforcement Triggers (USER_TRIGGERS)
              </h3>
            </div>
            <div className="space-y-2">
              {(data?.triggers || []).map((tr) => (
                <div key={tr.triggerName} className="rounded-xl border border-purple-100 bg-white p-3 text-xs">
                  <div className="flex items-center justify-between">
                    <span className="font-mono font-bold text-purple-900">{tr.triggerName}</span>
                    <span className="rounded-full bg-emerald-100 px-2 py-0.5 text-[10px] font-bold text-emerald-800">
                      {tr.status}
                    </span>
                  </div>
                  <div className="mt-1 text-[11px] text-slate-500">
                    Table: <strong className="text-slate-700">{tr.tableName}</strong> · {tr.triggerType}
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default function RulesHolidaysPage() {
  return (
    <ProtectedGate
      allowedRoles={['admin', 'owner', 'auditor']}
      title="Business Rules & Public Holidays"
      subtitle="Phase VI Weekday/Holiday Enforcement Triggers and FN_DAY_STATUS"
    >
      <RulesHolidaysContent />
    </ProtectedGate>
  );
}
