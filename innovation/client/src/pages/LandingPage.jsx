import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import {
  Search,
  ShieldCheck,
  Building2,
  MapPin,
  CheckCircle2,
  XCircle,
  AlertTriangle,
  HelpCircle,
  Lock,
  ArrowRight,
  Users,
  Clock,
  FileCheck2,
  Sparkles,
  Fingerprint,
  Eye,
  EyeOff,
  KeyRound,
} from 'lucide-react';
import { apiFetch, formatNumber } from '../lib/api';
import { useAuth } from '../context/AuthContext';

export default function LandingPage() {
  const { user, setAuthModalOpen } = useAuth();
  const [deceasedSearch, setDeceasedSearch] = useState('');
  const [visitorId, setVisitorId] = useState('');
  const [visitorName, setVisitorName] = useState('');
  const [showVisitorId, setShowVisitorId] = useState(false);
  const [autofillLoading, setAutofillLoading] = useState(false);
  const [autofillNote, setAutofillNote] = useState('');
  const [loading, setLoading] = useState(false);
  const [verifyError, setVerifyError] = useState('');
  const [verifyResult, setVerifyResult] = useState(null);

  const [stats, setStats] = useState(null);
  const [facilities, setFacilities] = useState([]);

  useEffect(() => {
    apiFetch('/api/public/stats')
      .then((res) => setStats(res.stats))
      .catch(() => {});
    apiFetch('/api/public/facilities')
      .then((res) => setFacilities(res.facilities || []))
      .catch(() => {});
  }, []);

  const handlePrivateTestFill = async (mode = 'name') => {
    if (!user || !['admin', 'owner'].includes(user.role)) {
      setAuthModalOpen(true);
      return;
    }
    setAutofillLoading(true);
    setVerifyError('');
    setVerifyResult(null);
    try {
      const sample = await apiFetch('/api/admin/test-sample?personId=232');
      setDeceasedSearch(mode === 'id' ? sample.deceasedId : sample.deceasedName);
      setVisitorId(sample.relativeIdNumber);
      setVisitorName(sample.relativeName);
      setShowVisitorId(false);
      setAutofillNote(
        `Privately populated from Oracle (${sample.deceasedName} / ${sample.relativeName}, ${sample.relationship}; IDs masked: ${sample.deceasedIdMasked} & ${sample.relativeIdMasked}).`
      );
    } catch (err) {
      setVerifyError(err.message);
    } finally {
      setAutofillLoading(false);
    }
  };

  const handleVerify = async (e) => {
    e.preventDefault();
    setVerifyError('');
    setVerifyResult(null);

    const cleanedSearch = deceasedSearch.trim();
    const cleanedVisitorId = visitorId.replace(/\s+/g, '');

    if (!cleanedSearch) {
      setVerifyError("Please enter the deceased person's full name or 16-digit ID number.");
      return;
    }
    if (!/^\d{16}$/.test(cleanedVisitorId)) {
      setVerifyError('Your personal identification number must be exactly 16 digits.');
      return;
    }

    setLoading(true);
    try {
      const res = await apiFetch('/api/public/verify', {
        method: 'POST',
        body: {
          deceasedSearch: cleanedSearch,
          visitorId: cleanedVisitorId,
        },
      });
      setVerifyResult(res);
    } catch (err) {
      setVerifyError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="pb-20">
      {/* Hero + Prominent FIND SOMEONE Experience */}
      <section className="kt-gradient-hero border-b border-purple-100/80 pt-10 pb-16">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <div className="grid items-start gap-10 lg:grid-cols-12">
            {/* Left Copy */}
            <div className="lg:col-span-5 lg:pt-4 space-y-6">
              <div className="inline-flex items-center gap-2 rounded-full border border-purple-200 bg-white/90 px-3.5 py-1.5 text-xs font-semibold text-purple-800 shadow-xs">
                <ShieldCheck className="h-4 w-4 text-purple-600" />
                <span>Verified Family Location Support · Oracle PL/SQL</span>
              </div>

              <h1 className="font-display text-4xl font-extrabold tracking-tight text-purple-950 sm:text-5xl leading-[1.1]">
                Locate Your Loved One{' '}
                <span className="bg-gradient-to-r from-purple-700 to-violet-500 bg-clip-text text-transparent">
                  Safely &amp; Privately
                </span>
              </h1>

              <p className="text-base leading-relaxed text-slate-600">
                KinTrace connects hospitals, mortuaries, and families through a centralized,
                privacy-protected Oracle database. Holding locations are released{' '}
                <strong className="text-purple-900">strictly after relationship verification</strong>{' '}
                via <code className="rounded bg-purple-100/80 px-1.5 py-0.5 font-mono text-xs text-purple-900">SP_VERIFY_VISITOR</code>.
              </p>

              {/* Live Aggregate Metrics */}
              <div className="grid grid-cols-2 gap-3 pt-1 sm:grid-cols-2">
                <div className="kt-card rounded-2xl p-4">
                  <div className="flex items-center gap-2 text-xs font-semibold text-purple-700">
                    <Users className="h-4 w-4" />
                    <span>Registered Records</span>
                  </div>
                  <div className="mt-1 font-display text-2xl font-extrabold text-purple-950">
                    {stats ? formatNumber(stats.totalDeceased) : '—'}
                  </div>
                  <div className="text-[11px] text-slate-500">Live Oracle 21c XE count</div>
                </div>
                <div className="kt-card rounded-2xl p-4">
                  <div className="flex items-center gap-2 text-xs font-semibold text-purple-700">
                    <Building2 className="h-4 w-4" />
                    <span>Partner Facilities</span>
                  </div>
                  <div className="mt-1 font-display text-2xl font-extrabold text-purple-950">
                    {stats ? formatNumber(stats.totalFacilities) : '—'}
                  </div>
                  <div className="text-[11px] text-slate-500">Hospitals &amp; mortuaries</div>
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-3 pt-1">
                <Link
                  to="/showcase"
                  className="inline-flex items-center gap-1.5 rounded-xl border border-purple-200 bg-white px-4 py-2.5 text-xs font-bold text-purple-800 shadow-xs transition hover:border-purple-400 hover:bg-purple-50"
                >
                  <span>Explore Phases 0–VI</span>
                  <ArrowRight className="h-3.5 w-3.5" />
                </Link>
                <Link
                  to="/analytics"
                  className="inline-flex items-center gap-1.5 rounded-xl bg-purple-100/80 px-4 py-2.5 text-xs font-bold text-purple-900 transition hover:bg-purple-200/80"
                >
                  <span>Institutional Analytics</span>
                  <ArrowRight className="h-3.5 w-3.5" />
                </Link>
              </div>
            </div>

            {/* Right Centerpiece: FIND SOMEONE Card */}
            <div className="lg:col-span-7">
              <div className="kt-card overflow-hidden rounded-3xl border-purple-200/90 shadow-xl shadow-purple-900/10">
                <div className="kt-purple-banner px-6 py-5 text-white sm:px-8">
                  <div className="flex items-center justify-between gap-4">
                    <div>
                      <div className="flex items-center gap-2">
                        <Search className="h-5 w-5 text-purple-200" />
                        <span className="text-xs font-bold uppercase tracking-widest text-purple-200">
                          Public Family Verification Portal
                        </span>
                      </div>
                      <h2 className="mt-1 font-display text-2xl font-extrabold">FIND SOMEONE</h2>
                    </div>
                    <div className="hidden sm:flex items-center gap-1.5 rounded-full bg-white/15 px-3 py-1.5 text-[11px] font-semibold backdrop-blur">
                      <Lock className="h-3.5 w-3.5 text-purple-200" />
                      <span>No Account Needed</span>
                    </div>
                  </div>
                </div>

                <form onSubmit={handleVerify} className="p-6 sm:p-8 space-y-5">
                  <div>
                    <label className="mb-1.5 block text-xs font-bold uppercase tracking-wider text-purple-900">
                      1. Deceased Person’s Identifying Detail <span className="text-rose-500">*</span>
                    </label>
                    <div className="relative">
                      <Search className="pointer-events-none absolute left-3.5 top-3.5 h-4 w-4 text-purple-400" />
                      <input
                        type="text"
                        value={deceasedSearch}
                        onChange={(e) => setDeceasedSearch(e.target.value)}
                        placeholder="Enter Full Name (e.g. Claude Hakizimana) or 16-digit ID Number"
                        className="w-full rounded-xl border border-purple-200 bg-purple-50/30 py-3 pl-10 pr-4 text-sm text-slate-900 outline-none transition focus:border-purple-600 focus:bg-white focus:ring-4 focus:ring-purple-100"
                        required
                      />
                    </div>
                    <p className="mt-1 text-[11px] text-slate-500">
                      Oracle <code className="font-mono text-purple-700">FN_FIND_PERSON</code> automatically detects 16-digit ID numbers or performs case-insensitive name lookup.
                    </p>
                  </div>

                  <div className="grid gap-4 sm:grid-cols-2">
                    <div>
                      <label className="mb-1.5 block text-xs font-bold uppercase tracking-wider text-purple-900">
                        2. Your 16-Digit ID Number <span className="text-rose-500">*</span>
                      </label>
                      <div className="relative">
                        <Fingerprint className="pointer-events-none absolute left-3.5 top-3.5 h-4 w-4 text-purple-400" />
                        <input
                          type={showVisitorId ? 'text' : 'password'}
                          value={visitorId}
                          onChange={(e) => setVisitorId(e.target.value.replace(/[^\d]/g, '').slice(0, 16))}
                          placeholder="16-digit National / Personal ID"
                          maxLength={16}
                          autoComplete="off"
                          className="w-full rounded-xl border border-purple-200 bg-purple-50/30 py-3 pl-10 pr-10 font-mono text-sm text-slate-900 outline-none transition focus:border-purple-600 focus:bg-white focus:ring-4 focus:ring-purple-100"
                          required
                        />
                        <button
                          type="button"
                          onClick={() => setShowVisitorId((v) => !v)}
                          className="absolute right-3 top-3 text-purple-400 hover:text-purple-700"
                          title={showVisitorId ? 'Mask ID number' : 'Show ID number'}
                          aria-label={showVisitorId ? 'Mask ID number' : 'Show ID number'}
                        >
                          {showVisitorId ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                        </button>
                      </div>
                      <div className="mt-1 flex items-center justify-between text-[11px]">
                        <span className="text-slate-500">Masked for privacy · verified via Oracle</span>
                        <span
                          className={`font-mono font-bold ${
                            visitorId.length === 16 ? 'text-emerald-600' : 'text-purple-600'
                          }`}
                        >
                          {visitorId.length}/16 digits
                        </span>
                      </div>
                    </div>

                    <div>
                      <label className="mb-1.5 block text-xs font-bold uppercase tracking-wider text-purple-900">
                        3. Your Full Name (Optional)
                      </label>
                      <input
                        type="text"
                        value={visitorName}
                        onChange={(e) => setVisitorName(e.target.value)}
                        placeholder="For your confirmation receipt"
                        className="w-full rounded-xl border border-purple-200 bg-purple-50/30 py-3 px-4 text-sm text-slate-900 outline-none transition focus:border-purple-600 focus:bg-white focus:ring-4 focus:ring-purple-100"
                      />
                      <p className="mt-1 text-[11px] text-slate-500">
                        Identity verification is enforced strictly by ID number.
                      </p>
                    </div>
                  </div>

                  {autofillNote && (
                    <div className="flex items-start gap-2 rounded-xl border border-purple-200 bg-purple-50/80 px-3.5 py-2.5 text-[11px] font-medium text-purple-900">
                      <KeyRound className="h-3.5 w-3.5 shrink-0 mt-0.5 text-purple-700" />
                      <span>{autofillNote}</span>
                    </div>
                  )}

                  {verifyError && (
                    <div className="flex items-start gap-2.5 rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-xs font-medium text-rose-800">
                      <XCircle className="h-4 w-4 shrink-0 mt-0.5 text-rose-600" />
                      <span>{verifyError}</span>
                    </div>
                  )}

                  <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between pt-1">
                    <div className="flex flex-wrap items-center gap-2">
                      {user && ['admin', 'owner'].includes(user.role) ? (
                        <>
                          <button
                            type="button"
                            disabled={autofillLoading}
                            onClick={() => handlePrivateTestFill('name')}
                            className="inline-flex items-center gap-1.5 rounded-lg border border-purple-200 bg-purple-50 px-3 py-1.5 text-[11px] font-bold text-purple-800 transition hover:bg-purple-100 disabled:opacity-50"
                          >
                            <KeyRound className="h-3.5 w-3.5" />
                            {autofillLoading ? 'Loading...' : 'Fill Existing DB Record (By Name)'}
                          </button>
                          <button
                            type="button"
                            disabled={autofillLoading}
                            onClick={() => handlePrivateTestFill('id')}
                            className="inline-flex items-center gap-1.5 rounded-lg border border-purple-200 bg-white px-3 py-1.5 text-[11px] font-semibold text-purple-700 transition hover:bg-purple-50 disabled:opacity-50"
                          >
                            Fill By 16-Digit ID
                          </button>
                        </>
                      ) : (
                        <button
                          type="button"
                          onClick={() => setAuthModalOpen(true)}
                          className="inline-flex items-center gap-1.5 rounded-lg border border-purple-200 bg-purple-50/70 px-3 py-1.5 text-[11px] font-semibold text-purple-800 transition hover:bg-purple-100"
                        >
                          <KeyRound className="h-3.5 w-3.5 text-purple-600" />
                          <span>Staff Sign-In for Private DB Test Autofill</span>
                        </button>
                      )}
                    </div>
                    <button
                      type="submit"
                      disabled={loading}
                      className="inline-flex items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-purple-700 to-violet-600 px-7 py-3.5 text-sm font-bold text-white shadow-lg shadow-purple-700/25 transition hover:from-purple-800 hover:to-violet-700 disabled:opacity-60"
                    >
                      <Search className="h-4 w-4" />
                      <span>{loading ? 'Verifying via Oracle...' : 'Verify & Search'}</span>
                    </button>
                  </div>

                  {/* Verification Result Panel */}
                  {verifyResult && (
                    <div className="pt-2">
                      {verifyResult.status === 'GRANTED' && verifyResult.record && (
                        <div className="overflow-hidden rounded-2xl border-2 border-emerald-300 bg-gradient-to-br from-emerald-50 via-white to-purple-50 p-5 shadow-md">
                          <div className="flex items-start gap-3">
                            <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-emerald-600 text-white">
                              <CheckCircle2 className="h-5 w-5" />
                            </div>
                            <div className="flex-1 space-y-3">
                              <div className="flex flex-wrap items-center justify-between gap-2">
                                <div>
                                  <span className="inline-block rounded-full bg-emerald-100 px-2.5 py-0.5 text-[11px] font-bold uppercase tracking-wider text-emerald-800">
                                    STATUS: GRANTED
                                  </span>
                                  <h3 className="mt-1 font-display text-lg font-extrabold text-slate-900">
                                    Relationship Verified — Authorized Location Disclosed
                                  </h3>
                                </div>
                                <span className="font-mono text-[11px] text-slate-500">
                                  {verifyResult.procedure}
                                </span>
                              </div>

                              <div className="grid gap-3 sm:grid-cols-2">
                                <div className="rounded-xl border border-purple-100 bg-white p-3.5">
                                  <div className="text-[11px] font-semibold uppercase tracking-wider text-slate-400">
                                    Verified Deceased Person
                                  </div>
                                  <div className="mt-1 text-base font-bold text-purple-950">
                                    {verifyResult.record.fullName}
                                  </div>
                                </div>
                                <div className="rounded-xl border border-purple-100 bg-white p-3.5">
                                  <div className="text-[11px] font-semibold uppercase tracking-wider text-slate-400">
                                    Current Holding Facility
                                  </div>
                                  <div className="mt-1 flex items-center gap-1.5 text-base font-bold text-purple-800">
                                    <MapPin className="h-4 w-4 shrink-0 text-purple-600" />
                                    <span>{verifyResult.record.location}</span>
                                  </div>
                                </div>
                              </div>

                              <div className="rounded-xl bg-purple-950/5 px-3.5 py-2.5 text-xs text-slate-700 leading-relaxed">
                                <strong>Next Step:</strong> Please visit the facility above with your official
                                identification document ({visitorId.slice(0, 4)}••••••••{visitorId.slice(-4)}) so
                                authorized institutional staff can assist with formal verification and claiming.
                                {visitorName ? ` Confirmation prepared for ${visitorName}.` : ''}
                              </div>
                            </div>
                          </div>
                        </div>
                      )}

                      {verifyResult.status === 'DENIED' && (
                        <div className="rounded-2xl border border-rose-200 bg-rose-50/90 p-5">
                          <div className="flex items-start gap-3">
                            <XCircle className="h-6 w-6 shrink-0 text-rose-600 mt-0.5" />
                            <div className="space-y-1.5">
                              <div className="flex items-center gap-2">
                                <span className="rounded-full bg-rose-100 px-2.5 py-0.5 text-[11px] font-bold uppercase text-rose-800">
                                  STATUS: DENIED
                                </span>
                                <span className="font-mono text-[11px] text-rose-600">{verifyResult.procedure}</span>
                              </div>
                              <p className="text-sm font-semibold text-rose-950">{verifyResult.message}</p>
                              <p className="text-xs text-rose-800/80">
                                If you are a legitimate family member whose identification number is not yet linked,
                                please contact the institutional registry office in person with supporting documentation.
                              </p>
                            </div>
                          </div>
                        </div>
                      )}

                      {verifyResult.status === 'NOT_FOUND' && (
                        <div className="rounded-2xl border border-amber-200 bg-amber-50/90 p-5">
                          <div className="flex items-start gap-3">
                            <HelpCircle className="h-6 w-6 shrink-0 text-amber-600 mt-0.5" />
                            <div className="space-y-1.5">
                              <span className="rounded-full bg-amber-100 px-2.5 py-0.5 text-[11px] font-bold uppercase text-amber-900">
                                STATUS: NOT_FOUND
                              </span>
                              <p className="text-sm font-semibold text-amber-950">{verifyResult.message}</p>
                            </div>
                          </div>
                        </div>
                      )}

                      {verifyResult.status === 'AMBIGUOUS' && (
                        <div className="rounded-2xl border border-purple-200 bg-purple-50 p-5">
                          <div className="flex items-start gap-3">
                            <AlertTriangle className="h-6 w-6 shrink-0 text-purple-700 mt-0.5" />
                            <div className="space-y-1.5">
                              <span className="rounded-full bg-purple-200/80 px-2.5 py-0.5 text-[11px] font-bold uppercase text-purple-900">
                                STATUS: AMBIGUOUS
                              </span>
                              <p className="text-sm font-semibold text-purple-950">{verifyResult.message}</p>
                            </div>
                          </div>
                        </div>
                      )}
                    </div>
                  )}
                </form>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* How KinTrace Verification Works */}
      <section className="mx-auto max-w-7xl px-4 pt-14 sm:px-6 lg:px-8">
        <div className="mb-8 flex flex-col justify-between gap-3 sm:flex-row sm:items-end">
          <div>
            <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
              Privacy-By-Design Architecture
            </span>
            <h2 className="mt-1 font-display text-2xl font-extrabold text-purple-950">
              How Secure Family Verification Works
            </h2>
          </div>
          <span className="text-xs font-medium text-slate-500">
            Zero direct table access for public queries · Definer-rights PL/SQL encapsulation
          </span>
        </div>

        <div className="grid gap-5 md:grid-cols-3">
          {[
            {
              step: '01',
              icon: Search,
              title: 'Submit Identifying Details',
              desc: "Enter the deceased person's full name or 16-digit ID along with your own 16-digit national identification number.",
            },
            {
              step: '02',
              icon: FileCheck2,
              title: 'Oracle SP_VERIFY_VISITOR Check',
              desc: 'The backend invokes SP_VERIFY_VISITOR using bind variables. FN_FIND_PERSON locates the record and FN_IS_RELATIVE_VERIFIED checks registered kinship.',
            },
            {
              step: '03',
              icon: Clock,
              title: 'Controlled Disclosure & 24h Alerts',
              desc: 'Only verified relatives receive the holding hospital/mortuary via FN_FACILITY_TEXT. Unclaimed cases over 24h automatically trigger relative alerts.',
            },
          ].map((item) => {
            const Icon = item.icon;
            return (
              <div key={item.step} className="kt-card kt-card-hover rounded-2xl p-6">
                <div className="mb-4 flex items-center justify-between">
                  <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-purple-100 text-purple-700">
                    <Icon className="h-5 w-5" />
                  </div>
                  <span className="font-display text-2xl font-extrabold text-purple-200">{item.step}</span>
                </div>
                <h3 className="font-display text-base font-bold text-purple-950">{item.title}</h3>
                <p className="mt-2 text-xs leading-relaxed text-slate-600">{item.desc}</p>
              </div>
            );
          })}
        </div>
      </section>

      {/* Partner Facilities Directory */}
      <section className="mx-auto max-w-7xl px-4 pt-14 sm:px-6 lg:px-8">
        <div className="mb-6 flex items-center justify-between">
          <div>
            <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
              Connected Institutions
            </span>
            <h2 className="mt-1 font-display text-2xl font-extrabold text-purple-950">
              Partner Hospitals &amp; Mortuaries
            </h2>
          </div>
          <span className="rounded-full bg-purple-100 px-3 py-1 text-xs font-bold text-purple-800">
            {facilities.length} Active Facilities
          </span>
        </div>

        <div className="grid gap-3.5 sm:grid-cols-2 lg:grid-cols-4">
          {facilities.map((f) => (
            <div key={f.facilityId} className="kt-card kt-card-hover rounded-2xl p-4">
              <div className="flex items-start justify-between gap-2">
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-purple-50 text-purple-700 border border-purple-100">
                  <Building2 className="h-4 w-4" />
                </div>
                <span
                  className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase tracking-wider ${
                    f.facilityType === 'MORTUARY'
                      ? 'bg-violet-100 text-violet-800'
                      : 'bg-purple-50 text-purple-700 border border-purple-200'
                  }`}
                >
                  {f.facilityType}
                </span>
              </div>
              <h3 className="mt-3 text-sm font-bold text-slate-900">{f.facilityName}</h3>
              <div className="mt-1 flex items-center gap-1 text-xs text-slate-500">
                <MapPin className="h-3.5 w-3.5 text-purple-500" />
                <span>{f.city}</span>
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* Institutional Banner */}
      <section className="mx-auto max-w-7xl px-4 pt-14 sm:px-6 lg:px-8">
        <div className="kt-purple-banner rounded-3xl p-8 text-white shadow-xl shadow-purple-900/15 sm:flex sm:items-center sm:justify-between">
          <div className="max-w-2xl space-y-2">
            <div className="inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3 py-1 text-[11px] font-semibold">
              <Sparkles className="h-3.5 w-3.5 text-purple-200" />
              <span>AUCA · INSY 8311 Database Development with PL/SQL</span>
            </div>
            <h3 className="font-display text-2xl font-extrabold">
              Need guidance or staff report explanations?
            </h3>
            <p className="text-sm text-purple-100/90">
              Use the integrated <strong>KinTrace Gemini AI Assistant</strong> in the bottom-right corner at any time
              to navigate verification steps or interpret live Oracle analytics and Phase VI audit logs.
            </p>
          </div>
          <div className="mt-5 flex shrink-0 gap-3 sm:mt-0">
            <Link
              to="/admin"
              className="rounded-xl bg-white px-5 py-3 text-xs font-bold text-purple-900 shadow-sm transition hover:bg-purple-50"
            >
              Open Admin Portal
            </Link>
            <Link
              to="/audit"
              className="rounded-xl border border-white/30 bg-white/10 px-5 py-3 text-xs font-bold text-white backdrop-blur transition hover:bg-white/20"
            >
              Audit Monitor
            </Link>
          </div>
        </div>
      </section>
    </div>
  );
}
