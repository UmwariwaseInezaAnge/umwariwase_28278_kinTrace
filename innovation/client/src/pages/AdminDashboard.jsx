import React, { useState, useEffect, useCallback } from 'react';
import {
  Users,
  BriefcaseMedical,
  UserPlus,
  Building2,
  Search,
  Plus,
  CheckCircle2,
  AlertCircle,
  Eye,
  X,
  CalendarClock,
  ChevronLeft,
  ChevronRight,
  HeartHandshake,
  Tag,
  Package,
  RefreshCw,
} from 'lucide-react';
import ProtectedGate from '../components/ProtectedGate';
import { apiFetch, formatDateTime, formatNumber } from '../lib/api';
import { useAuth } from '../context/AuthContext';

const emptyRelative = () => ({
  fullName: '',
  idNumber: '',
  phone: '+25078',
  email: '',
  relationship: 'PARENT',
});

function AdminDashboardContent() {
  const { user } = useAuth();
  const [activeTab, setActiveTab] = useState('deceased');
  const [reference, setReference] = useState({ states: [], locations: [], facilities: [], ruleStatus: null });
  const [banner, setBanner] = useState(null);

  // Deceased tab
  const [deceasedData, setDeceasedData] = useState({ items: [], total: 0, page: 1, limit: 15 });
  const [deceasedSearch, setDeceasedSearch] = useState('');
  const [deceasedStatus, setDeceasedStatus] = useState('');
  const [deceasedPage, setDeceasedPage] = useState(1);
  const [loadingTab, setLoadingTab] = useState(false);

  // Cases tab
  const [casesData, setCasesData] = useState({ items: [], total: 0, page: 1, limit: 15 });
  const [casesSearch, setCasesSearch] = useState('');
  const [casesStatus, setCasesStatus] = useState('');
  const [casesFacility, setCasesFacility] = useState('');
  const [casesPage, setCasesPage] = useState(1);

  // Relatives tab
  const [relativesData, setRelativesData] = useState({ items: [], total: 0, page: 1, limit: 15 });
  const [relSearch, setRelSearch] = useState('');
  const [relPage, setRelPage] = useState(1);

  // Facilities tab
  const [facilities, setFacilities] = useState([]);

  // Detail Drawer
  const [selectedPerson, setSelectedPerson] = useState(null);
  const [detailLoading, setDetailLoading] = useState(false);

  // Modals
  const [registerOpen, setRegisterOpen] = useState(false);
  const [regForm, setRegForm] = useState({
    fullName: '',
    idNumber: '',
    gender: 'MASCULINO',
    locationId: '',
    facilityId: '',
    relatives: [emptyRelative(), { ...emptyRelative(), relationship: 'SIBLING' }, { ...emptyRelative(), relationship: 'SPOUSE' }],
  });
  const [submitting, setSubmitting] = useState(false);

  const [addRelOpen, setAddRelOpen] = useState(false);
  const [addRelForm, setAddRelForm] = useState({
    personId: '',
    fullName: '',
    idNumber: '',
    phone: '+25078',
    email: '',
    relationship: 'SPOUSE',
  });

  const [claimTarget, setClaimTarget] = useState(null);

  useEffect(() => {
    apiFetch('/api/admin/reference')
      .then((res) => {
        setReference(res);
        setRegForm((prev) => ({
          ...prev,
          locationId: prev.locationId || String(res.locations?.[0]?.locationId || ''),
          facilityId: prev.facilityId || String(res.facilities?.[0]?.facilityId || ''),
        }));
      })
      .catch(() => {});
  }, []);

  const loadDeceased = useCallback(async () => {
    setLoadingTab(true);
    try {
      const params = new URLSearchParams({
        page: String(deceasedPage),
        limit: '15',
        ...(deceasedSearch ? { search: deceasedSearch } : {}),
        ...(deceasedStatus ? { status: deceasedStatus } : {}),
      });
      const res = await apiFetch(`/api/admin/deceased?${params}`);
      setDeceasedData(res);
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Error', message: err.message });
    } finally {
      setLoadingTab(false);
    }
  }, [deceasedPage, deceasedSearch, deceasedStatus]);

  const loadCases = useCallback(async () => {
    setLoadingTab(true);
    try {
      const params = new URLSearchParams({
        page: String(casesPage),
        limit: '15',
        ...(casesSearch ? { search: casesSearch } : {}),
        ...(casesStatus ? { status: casesStatus } : {}),
        ...(casesFacility ? { facility: casesFacility } : {}),
      });
      const res = await apiFetch(`/api/admin/cases?${params}`);
      setCasesData(res);
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Error', message: err.message });
    } finally {
      setLoadingTab(false);
    }
  }, [casesPage, casesSearch, casesStatus, casesFacility]);

  const loadRelatives = useCallback(async () => {
    setLoadingTab(true);
    try {
      const params = new URLSearchParams({
        page: String(relPage),
        limit: '15',
        ...(relSearch ? { search: relSearch } : {}),
      });
      const res = await apiFetch(`/api/admin/relatives?${params}`);
      setRelativesData(res);
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Error', message: err.message });
    } finally {
      setLoadingTab(false);
    }
  }, [relPage, relSearch]);

  const loadFacilities = useCallback(async () => {
    setLoadingTab(true);
    try {
      const res = await apiFetch('/api/admin/facilities');
      setFacilities(res.facilities || []);
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Error', message: err.message });
    } finally {
      setLoadingTab(false);
    }
  }, []);

  useEffect(() => {
    if (activeTab === 'deceased') loadDeceased();
    else if (activeTab === 'cases') loadCases();
    else if (activeTab === 'relatives') loadRelatives();
    else if (activeTab === 'facilities') loadFacilities();
  }, [activeTab, loadDeceased, loadCases, loadRelatives, loadFacilities]);

  const openPersonDetail = async (personId) => {
    setDetailLoading(true);
    setSelectedPerson({ loading: true });
    try {
      const res = await apiFetch(`/api/admin/deceased/${personId}`);
      setSelectedPerson(res);
    } catch (err) {
      setSelectedPerson(null);
      setBanner({ type: 'error', title: err.code || 'Error', message: err.message });
    } finally {
      setDetailLoading(false);
    }
  };

  const handleRegisterSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setBanner(null);
    try {
      const res = await apiFetch('/api/admin/deceased/register', {
        method: 'POST',
        body: regForm,
      });
      setBanner({ type: 'success', title: 'SP_REGISTER_DECEASED Committed', message: res.message });
      setRegisterOpen(false);
      setRegForm({
        fullName: '',
        idNumber: '',
        gender: 'MASCULINO',
        locationId: String(reference.locations?.[0]?.locationId || ''),
        facilityId: String(reference.facilities?.[0]?.facilityId || ''),
        relatives: [emptyRelative(), { ...emptyRelative(), relationship: 'SIBLING' }, { ...emptyRelative(), relationship: 'SPOUSE' }],
      });
      loadDeceased();
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Oracle Rule Refusal', message: err.message });
    } finally {
      setSubmitting(false);
    }
  };

  const handleAddRelativeSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setBanner(null);
    try {
      const res = await apiFetch('/api/admin/relatives', {
        method: 'POST',
        body: addRelForm,
      });
      setBanner({ type: 'success', title: 'SP_ADD_RELATIVE Committed', message: res.message });
      setAddRelOpen(false);
      setAddRelForm({ personId: '', fullName: '', idNumber: '', phone: '+25078', email: '', relationship: 'SPOUSE' });
      loadRelatives();
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Oracle Rule Refusal', message: err.message });
    } finally {
      setSubmitting(false);
    }
  };

  const handleConfirmClaim = async () => {
    if (!claimTarget) return;
    setSubmitting(true);
    setBanner(null);
    try {
      const res = await apiFetch(`/api/admin/cases/${claimTarget.caseId}/claim`, { method: 'POST' });
      setBanner({ type: 'success', title: 'SP_MARK_CLAIMED Committed', message: res.message });
      setClaimTarget(null);
      loadCases();
    } catch (err) {
      setBanner({ type: 'error', title: err.code || 'Oracle Rule Refusal', message: err.message });
      setClaimTarget(null);
    } finally {
      setSubmitting(false);
    }
  };

  const rule = reference.ruleStatus;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8 space-y-6">
      {/* Header + Live Phase VI Rule Status Banner */}
      <div className="flex flex-col gap-4 lg:flex-row lg:items-center lg:justify-between">
        <div>
          <span className="text-xs font-bold uppercase tracking-widest text-purple-700">
            Institutional Operations · Connected as {user?.oracleUser}
          </span>
          <h1 className="mt-1 font-display text-3xl font-extrabold text-purple-950">
            Administration Dashboard
          </h1>
          <p className="mt-1 text-sm text-slate-600">
            Manage deceased persons, forensic cases, verified relatives, partner facilities, and formal claiming.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          {rule && (
            <div
              className={`flex items-center gap-2.5 rounded-2xl border px-4 py-2.5 text-xs font-semibold ${
                rule.status === 'ALLOWED'
                  ? 'border-emerald-200 bg-emerald-50 text-emerald-800'
                  : 'border-amber-200 bg-amber-50 text-amber-900'
              }`}
            >
              <CalendarClock className="h-4 w-4 shrink-0" />
              <div>
                <div className="font-bold">
                  Oracle FN_DAY_STATUS: {rule.status}
                </div>
                <div className="text-[11px] opacity-85">
                  {rule.dayName}, {rule.date} · {rule.status === 'ALLOWED' ? 'DML permitted & audited' : 'DML blocked by triggers'}
                </div>
              </div>
            </div>
          )}

          <button
            onClick={() => setRegisterOpen(true)}
            className="inline-flex items-center gap-2 rounded-xl bg-purple-700 px-4 py-3 text-xs font-bold text-white shadow-md shadow-purple-700/25 transition hover:bg-purple-800"
          >
            <Plus className="h-4 w-4" />
            Register Deceased Person
          </button>
          <button
            onClick={() => setAddRelOpen(true)}
            className="inline-flex items-center gap-2 rounded-xl border border-purple-200 bg-white px-4 py-3 text-xs font-bold text-purple-800 transition hover:bg-purple-50"
          >
            <UserPlus className="h-4 w-4" />
            Add / Link Relative
          </button>
        </div>
      </div>

      {/* Feedback Banner */}
      {banner && (
        <div
          className={`flex items-start justify-between gap-3 rounded-2xl border p-4 text-xs ${
            banner.type === 'success'
              ? 'border-emerald-200 bg-emerald-50 text-emerald-900'
              : 'border-rose-200 bg-rose-50 text-rose-900'
          }`}
        >
          <div className="flex items-start gap-2.5">
            {banner.type === 'success' ? (
              <CheckCircle2 className="h-4 w-4 shrink-0 text-emerald-600 mt-0.5" />
            ) : (
              <AlertCircle className="h-4 w-4 shrink-0 text-rose-600 mt-0.5" />
            )}
            <div>
              <div className="font-bold">{banner.title}</div>
              <div className="mt-0.5">{banner.message}</div>
            </div>
          </div>
          <button onClick={() => setBanner(null)} className="opacity-60 hover:opacity-100">
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {/* Tabs */}
      <div className="flex flex-wrap gap-2 border-b border-purple-100 pb-3">
        {[
          { id: 'deceased', label: 'Deceased Persons', icon: Users },
          { id: 'cases', label: 'Forensic Cases & Claiming', icon: BriefcaseMedical },
          { id: 'relatives', label: 'Relatives Directory', icon: HeartHandshake },
          { id: 'facilities', label: 'Partner Facilities', icon: Building2 },
        ].map((t) => {
          const Icon = t.icon;
          const active = activeTab === t.id;
          return (
            <button
              key={t.id}
              onClick={() => setActiveTab(t.id)}
              className={`inline-flex items-center gap-2 rounded-xl px-4 py-2.5 text-xs font-bold transition ${
                active
                  ? 'bg-purple-700 text-white shadow-sm shadow-purple-700/25'
                  : 'bg-white text-slate-600 border border-purple-100 hover:bg-purple-50 hover:text-purple-900'
              }`}
            >
              <Icon className="h-4 w-4" />
              {t.label}
            </button>
          );
        })}
      </div>

      {/* TAB 1: DECEASED PERSONS */}
      {activeTab === 'deceased' && (
        <div className="kt-card overflow-hidden rounded-2xl">
          <div className="flex flex-col gap-3 border-b border-purple-100 bg-purple-50/40 p-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="relative flex-1 max-w-md">
              <Search className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-purple-400" />
              <input
                type="text"
                value={deceasedSearch}
                onChange={(e) => {
                  setDeceasedSearch(e.target.value);
                  setDeceasedPage(1);
                }}
                placeholder="Search by full name or 16-digit ID..."
                className="w-full rounded-xl border border-purple-200 bg-white py-2 pl-9 pr-3 text-xs outline-none focus:border-purple-600"
              />
            </div>
            <div className="flex items-center gap-2">
              <select
                value={deceasedStatus}
                onChange={(e) => {
                  setDeceasedStatus(e.target.value);
                  setDeceasedPage(1);
                }}
                className="rounded-xl border border-purple-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 outline-none"
              >
                <option value="">All Claim Statuses</option>
                <option value="UNCLAIMED">UNCLAIMED</option>
                <option value="CLAIMED">CLAIMED</option>
              </select>
              <button
                onClick={loadDeceased}
                className="rounded-xl border border-purple-200 bg-white p-2 text-purple-700 hover:bg-purple-50"
                title="Refresh"
              >
                <RefreshCw className={`h-4 w-4 ${loadingTab ? 'animate-spin' : ''}`} />
              </button>
              <span className="text-xs font-semibold text-slate-500">
                {formatNumber(deceasedData.total)} records
              </span>
            </div>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
                <tr>
                  <th className="px-4 py-3">ID / Name</th>
                  <th className="px-4 py-3">16-Digit ID</th>
                  <th className="px-4 py-3">Gender &amp; Age</th>
                  <th className="px-4 py-3">Holding Facility</th>
                  <th className="px-4 py-3">Relatives</th>
                  <th className="px-4 py-3">Status</th>
                  <th className="px-4 py-3 text-right">Profile</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {deceasedData.items.map((row) => (
                  <tr key={row.personId} className="hover:bg-purple-50/40 transition-colors">
                    <td className="px-4 py-3">
                      <div className="font-bold text-slate-900">{row.fullName}</div>
                      <div className="text-[11px] text-slate-400">Person #{row.personId} · {row.foundState || '—'}</div>
                    </td>
                    <td className="px-4 py-3 font-mono text-purple-900">{row.idNumber}</td>
                    <td className="px-4 py-3">
                      <div>{row.gender}</div>
                      <div className="text-[11px] text-slate-400">
                        {row.ageMin ? `${row.ageMin}${row.ageMax && row.ageMax !== row.ageMin ? `–${row.ageMax}` : ''} yrs` : 'Age N/A'}
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <div className="font-semibold text-slate-800">{row.facilityName || '—'}</div>
                      <div className="text-[11px] text-slate-400">{row.facilityCity || ''}</div>
                    </td>
                    <td className="px-4 py-3">
                      <span
                        className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                          row.relativeCount >= 3
                            ? 'bg-purple-100 text-purple-800'
                            : 'bg-amber-100 text-amber-800'
                        }`}
                      >
                        {row.relativeCount} linked
                      </span>
                    </td>
                    <td className="px-4 py-3">
                      <span
                        className={`inline-flex rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                          row.claimStatus === 'CLAIMED'
                            ? 'bg-emerald-100 text-emerald-800'
                            : 'bg-amber-100 text-amber-800'
                        }`}
                      >
                        {row.claimStatus || 'UNASSIGNED'}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-right">
                      <button
                        onClick={() => openPersonDetail(row.personId)}
                        className="inline-flex items-center gap-1 rounded-lg bg-purple-50 px-2.5 py-1.5 text-[11px] font-bold text-purple-800 hover:bg-purple-100"
                      >
                        <Eye className="h-3.5 w-3.5" />
                        Inspect
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <Pagination
            page={deceasedPage}
            total={deceasedData.total}
            limit={15}
            onChange={setDeceasedPage}
          />
        </div>
      )}

      {/* TAB 2: FORENSIC CASES & CLAIMING */}
      {activeTab === 'cases' && (
        <div className="kt-card overflow-hidden rounded-2xl">
          <div className="flex flex-col gap-3 border-b border-purple-100 bg-purple-50/40 p-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="relative flex-1 max-w-md">
              <Search className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-purple-400" />
              <input
                type="text"
                value={casesSearch}
                onChange={(e) => {
                  setCasesSearch(e.target.value);
                  setCasesPage(1);
                }}
                placeholder="Search VW_CASE_REPORT by name, ID, or state..."
                className="w-full rounded-xl border border-purple-200 bg-white py-2 pl-9 pr-3 text-xs outline-none focus:border-purple-600"
              />
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <select
                value={casesFacility}
                onChange={(e) => {
                  setCasesFacility(e.target.value);
                  setCasesPage(1);
                }}
                className="rounded-xl border border-purple-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 outline-none"
              >
                <option value="">All Facilities</option>
                {reference.facilities.map((f) => (
                  <option key={f.facilityId} value={f.facilityName}>{f.facilityName}</option>
                ))}
              </select>
              <select
                value={casesStatus}
                onChange={(e) => {
                  setCasesStatus(e.target.value);
                  setCasesPage(1);
                }}
                className="rounded-xl border border-purple-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 outline-none"
              >
                <option value="">All Statuses</option>
                <option value="UNCLAIMED">UNCLAIMED</option>
                <option value="CLAIMED">CLAIMED</option>
              </select>
            </div>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
                <tr>
                  <th className="px-4 py-3">Case #</th>
                  <th className="px-4 py-3">Deceased Person</th>
                  <th className="px-4 py-3">Found Location</th>
                  <th className="px-4 py-3">Holding Facility</th>
                  <th className="px-4 py-3">Hours Unclaimed</th>
                  <th className="px-4 py-3">Status</th>
                  <th className="px-4 py-3 text-right">Claim Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {casesData.items.map((c) => (
                  <tr key={c.caseId} className="hover:bg-purple-50/40">
                    <td className="px-4 py-3 font-mono font-bold text-purple-900">#{c.caseId}</td>
                    <td className="px-4 py-3">
                      <div className="font-bold text-slate-900">{c.fullName}</div>
                      <div className="font-mono text-[11px] text-slate-400">{c.idNumber}</div>
                    </td>
                    <td className="px-4 py-3">
                      <div>{c.foundState}</div>
                      <div className="text-[11px] text-slate-400">{c.foundMunicipality || '—'}</div>
                    </td>
                    <td className="px-4 py-3">
                      <div className="font-semibold text-slate-800">{c.facilityName}</div>
                      <div className="text-[11px] text-slate-400">{c.facilityType} · {c.facilityCity}</div>
                    </td>
                    <td className="px-4 py-3 font-mono">
                      {c.claimStatus === 'CLAIMED' ? (
                        <span className="text-emerald-700 text-[11px]">Claimed {formatDateTime(c.claimedAt)}</span>
                      ) : (
                        <span className="font-bold text-purple-800">{formatNumber(Math.round(c.hoursUnclaimed || 0))}h</span>
                      )}
                    </td>
                    <td className="px-4 py-3">
                      <span
                        className={`inline-flex rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                          c.claimStatus === 'CLAIMED'
                            ? 'bg-emerald-100 text-emerald-800'
                            : 'bg-amber-100 text-amber-800'
                        }`}
                      >
                        {c.claimStatus}
                      </span>
                    </td>
                    <td className="px-4 py-3 text-right">
                      {c.claimStatus === 'UNCLAIMED' ? (
                        <button
                          onClick={() => setClaimTarget(c)}
                          className="rounded-lg bg-purple-700 px-3 py-1.5 text-[11px] font-bold text-white transition hover:bg-purple-800"
                        >
                          Mark Claimed
                        </button>
                      ) : (
                        <span className="text-[11px] font-semibold text-emerald-600">Completed ✓</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <Pagination page={casesPage} total={casesData.total} limit={15} onChange={setCasesPage} />
        </div>
      )}

      {/* TAB 3: RELATIVES */}
      {activeTab === 'relatives' && (
        <div className="kt-card overflow-hidden rounded-2xl">
          <div className="flex flex-col gap-3 border-b border-purple-100 bg-purple-50/40 p-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="relative flex-1 max-w-md">
              <Search className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-purple-400" />
              <input
                type="text"
                value={relSearch}
                onChange={(e) => {
                  setRelSearch(e.target.value);
                  setRelPage(1);
                }}
                placeholder="Search relatives by name, 16-digit ID, or phone..."
                className="w-full rounded-xl border border-purple-200 bg-white py-2 pl-9 pr-3 text-xs outline-none focus:border-purple-600"
              />
            </div>
            <span className="text-xs font-semibold text-slate-500">
              {formatNumber(relativesData.total)} registered relatives
            </span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-purple-50/70 text-[11px] font-bold uppercase tracking-wider text-purple-900">
                <tr>
                  <th className="px-4 py-3">Relative</th>
                  <th className="px-4 py-3">16-Digit ID</th>
                  <th className="px-4 py-3">Phone &amp; Email</th>
                  <th className="px-4 py-3">Linked Deceased Records</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-purple-50">
                {relativesData.items.map((r) => (
                  <tr key={r.relativeId} className="hover:bg-purple-50/40">
                    <td className="px-4 py-3">
                      <div className="font-bold text-slate-900">{r.fullName}</div>
                      <div className="text-[11px] text-slate-400">Relative #{r.relativeId}</div>
                    </td>
                    <td className="px-4 py-3 font-mono text-purple-900">{r.idNumber}</td>
                    <td className="px-4 py-3">
                      <div className="font-mono text-slate-800">{r.phone}</div>
                      <div className="text-[11px] text-slate-400">{r.email || 'No email'}</div>
                    </td>
                    <td className="px-4 py-3">
                      <span className="inline-block rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800 mr-2">
                        {r.linkedPersons} linked
                      </span>
                      <span className="text-slate-600">{r.linkedSummary || '—'}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <Pagination page={relPage} total={relativesData.total} limit={15} onChange={setRelPage} />
        </div>
      )}

      {/* TAB 4: FACILITIES */}
      {activeTab === 'facilities' && (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {facilities.map((f) => {
            const pctClaimed = f.totalCases ? Math.round((f.claimedCases / f.totalCases) * 100) : 0;
            return (
              <div key={f.facilityId} className="kt-card kt-card-hover rounded-2xl p-5 space-y-4">
                <div className="flex items-start justify-between">
                  <div className="rounded-xl bg-purple-100 p-2.5 text-purple-700">
                    <Building2 className="h-5 w-5" />
                  </div>
                  <span className="rounded-full bg-purple-50 border border-purple-200 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
                    {f.facilityType}
                  </span>
                </div>
                <div>
                  <h3 className="font-display text-base font-bold text-purple-950">{f.facilityName}</h3>
                  <p className="text-xs text-slate-500">{f.city}</p>
                </div>
                <div className="grid grid-cols-3 gap-2 rounded-xl bg-purple-50/70 p-3 text-center">
                  <div>
                    <div className="font-display text-lg font-extrabold text-purple-950">{f.totalCases}</div>
                    <div className="text-[10px] font-semibold text-slate-500">Total</div>
                  </div>
                  <div>
                    <div className="font-display text-lg font-extrabold text-amber-700">{f.unclaimedCases}</div>
                    <div className="text-[10px] font-semibold text-slate-500">Unclaimed</div>
                  </div>
                  <div>
                    <div className="font-display text-lg font-extrabold text-emerald-700">{f.claimedCases}</div>
                    <div className="text-[10px] font-semibold text-slate-500">Claimed</div>
                  </div>
                </div>
                <div>
                  <div className="mb-1 flex justify-between text-[11px] font-semibold text-slate-500">
                    <span>Claim Rate</span>
                    <span>{pctClaimed}%</span>
                  </div>
                  <div className="h-2 w-full overflow-hidden rounded-full bg-purple-100">
                    <div className="h-full rounded-full bg-purple-600" style={{ width: `${Math.max(pctClaimed, 3)}%` }} />
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* DETAIL DRAWER FOR DECEASED PERSON */}
      {selectedPerson && (
        <div className="fixed inset-0 z-50 flex justify-end bg-purple-950/45 backdrop-blur-xs">
          <div className="h-full w-full max-w-xl overflow-y-auto bg-white shadow-2xl">
            <div className="kt-purple-banner sticky top-0 z-10 flex items-center justify-between px-6 py-4 text-white">
              <div>
                <div className="text-[11px] font-semibold uppercase tracking-wider text-purple-200">
                  Forensic Record Profile
                </div>
                <h3 className="font-display text-lg font-bold">
                  {detailLoading ? 'Loading record...' : selectedPerson.person?.fullName}
                </h3>
              </div>
              <button
                onClick={() => setSelectedPerson(null)}
                className="rounded-lg bg-white/15 p-1.5 text-white hover:bg-white/25"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            {!detailLoading && selectedPerson.person && (
              <div className="p-6 space-y-6 text-xs">
                <div className="grid grid-cols-2 gap-3 rounded-2xl border border-purple-100 bg-purple-50/40 p-4">
                  <InfoItem label="Person ID" value={`#${selectedPerson.person.personId}`} />
                  <InfoItem label="16-Digit ID" value={selectedPerson.person.idNumber} mono />
                  <InfoItem label="Gender" value={selectedPerson.person.gender} />
                  <InfoItem
                    label="Age Range"
                    value={
                      selectedPerson.person.ageMin
                        ? `${selectedPerson.person.ageMin}–${selectedPerson.person.ageMax ?? selectedPerson.person.ageMin} yrs`
                        : 'Not recorded'
                    }
                  />
                  <InfoItem label="Height" value={selectedPerson.person.heightM ? `${selectedPerson.person.heightM} m` : '—'} />
                  <InfoItem label="Complexion / Skin" value={[selectedPerson.person.complexion, selectedPerson.person.skin].filter(Boolean).join(' · ') || '—'} />
                  <InfoItem label="Hair" value={selectedPerson.person.hair || '—'} />
                  <InfoItem label="Eyes" value={selectedPerson.person.eyes || '—'} />
                </div>

                {/* Forensic Cases */}
                <div>
                  <h4 className="mb-2 text-xs font-bold uppercase tracking-wider text-purple-900">
                    Forensic Case(s) ({selectedPerson.cases.length})
                  </h4>
                  <div className="space-y-2">
                    {selectedPerson.cases.map((c) => (
                      <div key={c.caseId} className="rounded-xl border border-purple-100 p-3.5">
                        <div className="flex items-center justify-between">
                          <span className="font-bold text-purple-950">Case #{c.caseId} · {c.facilityName}</span>
                          <span
                            className={`rounded-full px-2 py-0.5 text-[10px] font-bold ${
                              c.claimStatus === 'CLAIMED' ? 'bg-emerald-100 text-emerald-800' : 'bg-amber-100 text-amber-800'
                            }`}
                          >
                            {c.claimStatus}
                          </span>
                        </div>
                        <p className="mt-1 text-slate-500">
                          Found in {c.foundState}{c.foundMunicipality ? `, ${c.foundMunicipality}` : ''} · Registered {formatDateTime(c.registeredAt)}
                        </p>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Identifying Marks & Belongings */}
                <div className="grid gap-4 sm:grid-cols-2">
                  <div>
                    <h4 className="mb-2 flex items-center gap-1.5 font-bold uppercase tracking-wider text-purple-900">
                      <Tag className="h-3.5 w-3.5" /> Identifying Marks ({selectedPerson.marks.length})
                    </h4>
                    {selectedPerson.marks.length === 0 ? (
                      <p className="text-slate-400">No marks recorded.</p>
                    ) : (
                      <ul className="space-y-1.5">
                        {selectedPerson.marks.map((m) => (
                          <li key={m.markId} className="rounded-lg bg-purple-50/60 p-2.5 border border-purple-100">
                            <span className="font-bold text-purple-800">{m.markType}:</span>{' '}
                            <span className="text-slate-600">{m.description || 'Recorded'}</span>
                          </li>
                        ))}
                      </ul>
                    )}
                  </div>
                  <div>
                    <h4 className="mb-2 flex items-center gap-1.5 font-bold uppercase tracking-wider text-purple-900">
                      <Package className="h-3.5 w-3.5" /> Belongings ({selectedPerson.belongings.length})
                    </h4>
                    {selectedPerson.belongings.length === 0 ? (
                      <p className="text-slate-400">No belongings recorded.</p>
                    ) : (
                      <ul className="space-y-1.5">
                        {selectedPerson.belongings.map((b) => (
                          <li key={b.belongingId} className="rounded-lg bg-purple-50/60 p-2.5 border border-purple-100">
                            <span className="font-bold text-purple-800">{b.belongingType}:</span>{' '}
                            <span className="text-slate-600">{b.description || 'Recorded'}</span>
                          </li>
                        ))}
                      </ul>
                    )}
                  </div>
                </div>

                {/* Registered Relatives */}
                <div>
                  <h4 className="mb-2 font-bold uppercase tracking-wider text-purple-900">
                    Registered Relatives ({selectedPerson.relatives.length})
                  </h4>
                  <div className="space-y-2">
                    {selectedPerson.relatives.map((r) => (
                      <div key={r.relativeId} className="flex items-center justify-between rounded-xl border border-purple-100 bg-white p-3">
                        <div>
                          <div className="font-bold text-slate-900">{r.fullName}</div>
                          <div className="font-mono text-[11px] text-slate-500">ID: {r.idNumber} · {r.phone}</div>
                        </div>
                        <span className="rounded-full bg-purple-100 px-2.5 py-0.5 text-[10px] font-bold text-purple-800">
                          {r.relationship}
                        </span>
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>
      )}

      {/* REGISTER DECEASED MODAL (SP_REGISTER_DECEASED) */}
      {registerOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-purple-950/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-3xl overflow-hidden rounded-2xl border border-purple-200 bg-white shadow-2xl">
            <div className="kt-purple-banner flex items-center justify-between px-6 py-4 text-white">
              <div>
                <h3 className="font-display text-lg font-bold">Register Deceased Person (SP_REGISTER_DECEASED)</h3>
                <p className="text-xs text-purple-100">
                  Atomic Oracle transaction: registers deceased person, forensic case, and at least 3 relatives.
                </p>
              </div>
              <button onClick={() => setRegisterOpen(false)} className="rounded-lg bg-white/15 p-1.5">
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleRegisterSubmit} className="max-h-[80vh] overflow-y-auto p-6 space-y-5 text-xs">
              <div className="grid gap-3 sm:grid-cols-3">
                <div className="sm:col-span-2">
                  <label className="mb-1 block font-bold text-slate-700">Full Name *</label>
                  <input
                    required
                    value={regForm.fullName}
                    onChange={(e) => setRegForm({ ...regForm, fullName: e.target.value })}
                    placeholder="e.g. Jean Pierre Nkurunziza"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none focus:border-purple-600"
                  />
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">16-Digit ID *</label>
                  <input
                    required
                    maxLength={16}
                    value={regForm.idNumber}
                    onChange={(e) => setRegForm({ ...regForm, idNumber: e.target.value.replace(/\D/g, '').slice(0, 16) })}
                    placeholder="16 numeric digits"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 font-mono outline-none focus:border-purple-600"
                  />
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Gender *</label>
                  <select
                    value={regForm.gender}
                    onChange={(e) => setRegForm({ ...regForm, gender: e.target.value })}
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  >
                    <option value="MASCULINO">MASCULINO</option>
                    <option value="FEMENINO">FEMENINO</option>
                    <option value="FEMENINO TRANS (MUJER TRANS)">FEMENINO TRANS (MUJER TRANS)</option>
                  </select>
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Found Location *</label>
                  <select
                    value={regForm.locationId}
                    onChange={(e) => setRegForm({ ...regForm, locationId: e.target.value })}
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  >
                    {reference.locations.map((l) => (
                      <option key={l.locationId} value={l.locationId}>
                        {l.stateName} — {l.municipality}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Holding Facility *</label>
                  <select
                    value={regForm.facilityId}
                    onChange={(e) => setRegForm({ ...regForm, facilityId: e.target.value })}
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  >
                    {reference.facilities.map((f) => (
                      <option key={f.facilityId} value={f.facilityId}>
                        {f.facilityName} ({f.city})
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="space-y-3">
                <div className="flex items-center justify-between">
                  <h4 className="font-bold uppercase tracking-wider text-purple-900">
                    Registered Relatives (Minimum 3 Required by PKG_KINTRACE_CONFIG)
                  </h4>
                  <button
                    type="button"
                    onClick={() => setRegForm({ ...regForm, relatives: [...regForm.relatives, emptyRelative()] })}
                    className="rounded-lg bg-purple-100 px-2.5 py-1 font-bold text-purple-800 hover:bg-purple-200"
                  >
                    + Add Row
                  </button>
                </div>

                {regForm.relatives.map((rel, idx) => (
                  <div key={idx} className="grid gap-2 rounded-xl border border-purple-100 bg-purple-50/40 p-3 sm:grid-cols-5">
                    <input
                      required
                      placeholder={`Relative #${idx + 1} Name`}
                      value={rel.fullName}
                      onChange={(e) => {
                        const copy = [...regForm.relatives];
                        copy[idx].fullName = e.target.value;
                        setRegForm({ ...regForm, relatives: copy });
                      }}
                      className="rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 outline-none"
                    />
                    <input
                      required
                      maxLength={16}
                      placeholder="16-digit ID"
                      value={rel.idNumber}
                      onChange={(e) => {
                        const copy = [...regForm.relatives];
                        copy[idx].idNumber = e.target.value.replace(/\D/g, '').slice(0, 16);
                        setRegForm({ ...regForm, relatives: copy });
                      }}
                      className="rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 font-mono outline-none"
                    />
                    <input
                      required
                      placeholder="+250788123456"
                      value={rel.phone}
                      onChange={(e) => {
                        const copy = [...regForm.relatives];
                        copy[idx].phone = e.target.value;
                        setRegForm({ ...regForm, relatives: copy });
                      }}
                      className="rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 font-mono outline-none"
                    />
                    <input
                      placeholder="Email (optional)"
                      value={rel.email}
                      onChange={(e) => {
                        const copy = [...regForm.relatives];
                        copy[idx].email = e.target.value;
                        setRegForm({ ...regForm, relatives: copy });
                      }}
                      className="rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 outline-none"
                    />
                    <select
                      value={rel.relationship}
                      onChange={(e) => {
                        const copy = [...regForm.relatives];
                        copy[idx].relationship = e.target.value;
                        setRegForm({ ...regForm, relatives: copy });
                      }}
                      className="rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 outline-none"
                    >
                      {['PARENT', 'CHILD', 'SPOUSE', 'SIBLING', 'OTHER'].map((r) => (
                        <option key={r} value={r}>{r}</option>
                      ))}
                    </select>
                  </div>
                ))}
              </div>

              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setRegisterOpen(false)}
                  className="rounded-xl border border-slate-200 px-4 py-2.5 font-bold text-slate-600"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  className="rounded-xl bg-purple-700 px-5 py-2.5 font-bold text-white shadow-sm hover:bg-purple-800 disabled:opacity-50"
                >
                  {submitting ? 'Executing SP_REGISTER_DECEASED...' : 'Submit Atomic Registration'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ADD RELATIVE MODAL (SP_ADD_RELATIVE) */}
      {addRelOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-purple-950/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-lg overflow-hidden rounded-2xl border border-purple-200 bg-white shadow-2xl">
            <div className="kt-purple-banner flex items-center justify-between px-6 py-4 text-white">
              <div>
                <h3 className="font-display text-lg font-bold">Add / Link Relative (SP_ADD_RELATIVE)</h3>
                <p className="text-xs text-purple-100">Existing relatives with the same 16-digit ID are automatically reused.</p>
              </div>
              <button onClick={() => setAddRelOpen(false)} className="rounded-lg bg-white/15 p-1.5">
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleAddRelativeSubmit} className="p-6 space-y-3 text-xs">
              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Deceased Person ID *</label>
                  <input
                    required
                    type="number"
                    value={addRelForm.personId}
                    onChange={(e) => setAddRelForm({ ...addRelForm, personId: e.target.value })}
                    placeholder="e.g. 303"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  />
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Relationship *</label>
                  <select
                    value={addRelForm.relationship}
                    onChange={(e) => setAddRelForm({ ...addRelForm, relationship: e.target.value })}
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  >
                    {['PARENT', 'CHILD', 'SPOUSE', 'SIBLING', 'OTHER'].map((r) => (
                      <option key={r} value={r}>{r}</option>
                    ))}
                  </select>
                </div>
                <div className="sm:col-span-2">
                  <label className="mb-1 block font-bold text-slate-700">Relative Full Name *</label>
                  <input
                    required
                    value={addRelForm.fullName}
                    onChange={(e) => setAddRelForm({ ...addRelForm, fullName: e.target.value })}
                    placeholder="Full name"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  />
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">16-Digit ID *</label>
                  <input
                    required
                    maxLength={16}
                    value={addRelForm.idNumber}
                    onChange={(e) => setAddRelForm({ ...addRelForm, idNumber: e.target.value.replace(/\D/g, '').slice(0, 16) })}
                    placeholder="16 numeric digits"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 font-mono outline-none"
                  />
                </div>
                <div>
                  <label className="mb-1 block font-bold text-slate-700">Phone (+8–15 digits) *</label>
                  <input
                    required
                    value={addRelForm.phone}
                    onChange={(e) => setAddRelForm({ ...addRelForm, phone: e.target.value })}
                    placeholder="+250788123456"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 font-mono outline-none"
                  />
                </div>
                <div className="sm:col-span-2">
                  <label className="mb-1 block font-bold text-slate-700">Email (optional)</label>
                  <input
                    type="email"
                    value={addRelForm.email}
                    onChange={(e) => setAddRelForm({ ...addRelForm, email: e.target.value })}
                    placeholder="relative@example.com"
                    className="w-full rounded-xl border border-purple-200 px-3 py-2 outline-none"
                  />
                </div>
              </div>
              <div className="flex justify-end gap-2 pt-3">
                <button
                  type="button"
                  onClick={() => setAddRelOpen(false)}
                  className="rounded-xl border border-slate-200 px-4 py-2 font-bold text-slate-600"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  className="rounded-xl bg-purple-700 px-5 py-2 font-bold text-white hover:bg-purple-800 disabled:opacity-50"
                >
                  {submitting ? 'Saving...' : 'Execute SP_ADD_RELATIVE'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* CONFIRM CLAIM MODAL (SP_MARK_CLAIMED) */}
      {claimTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-purple-950/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-md rounded-2xl border border-purple-200 bg-white p-6 shadow-2xl space-y-4">
            <h3 className="font-display text-lg font-bold text-purple-950">
              Confirm Formal Claim — Case #{claimTarget.caseId}
            </h3>
            <p className="text-xs leading-relaxed text-slate-600">
              This executes Oracle procedure <code className="font-mono text-purple-800">SP_MARK_CLAIMED</code> for{' '}
              <strong>{claimTarget.fullName}</strong> at <strong>{claimTarget.facilityName}</strong>. It locks the row
              with <code className="font-mono">FOR UPDATE</code>, sets status to <strong>CLAIMED</strong>, cancels any{' '}
              <strong>PENDING</strong> notifications, and writes a compound-trigger audit record.
            </p>
            <div className="flex justify-end gap-2">
              <button
                onClick={() => setClaimTarget(null)}
                className="rounded-xl border border-slate-200 px-4 py-2 text-xs font-bold text-slate-600"
              >
                Cancel
              </button>
              <button
                onClick={handleConfirmClaim}
                disabled={submitting}
                className="rounded-xl bg-purple-700 px-5 py-2 text-xs font-bold text-white hover:bg-purple-800 disabled:opacity-50"
              >
                {submitting ? 'Processing...' : 'Confirm & Mark Claimed'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

function InfoItem({ label, value, mono }) {
  return (
    <div>
      <div className="text-[10px] font-bold uppercase tracking-wider text-slate-400">{label}</div>
      <div className={`mt-0.5 font-semibold text-slate-900 ${mono ? 'font-mono' : ''}`}>{value}</div>
    </div>
  );
}

function Pagination({ page, total, limit, onChange }) {
  const totalPages = Math.max(1, Math.ceil(total / limit));
  return (
    <div className="flex items-center justify-between border-t border-purple-100 bg-purple-50/30 px-4 py-3 text-xs text-slate-600">
      <span>
        Page <strong>{page}</strong> of <strong>{totalPages}</strong> ({formatNumber(total)} total)
      </span>
      <div className="flex items-center gap-1.5">
        <button
          disabled={page <= 1}
          onClick={() => onChange(page - 1)}
          className="inline-flex items-center gap-1 rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 font-semibold text-purple-800 disabled:opacity-40"
        >
          <ChevronLeft className="h-3.5 w-3.5" /> Prev
        </button>
        <button
          disabled={page >= totalPages}
          onClick={() => onChange(page + 1)}
          className="inline-flex items-center gap-1 rounded-lg border border-purple-200 bg-white px-2.5 py-1.5 font-semibold text-purple-800 disabled:opacity-40"
        >
          Next <ChevronRight className="h-3.5 w-3.5" />
        </button>
      </div>
    </div>
  );
}

export default function AdminDashboard() {
  return (
    <ProtectedGate
      allowedRoles={['admin', 'owner']}
      title="KinTrace Administration Dashboard"
      subtitle="Manage deceased persons, forensic cases, relatives, facilities, and claiming"
    >
      <AdminDashboardContent />
    </ProtectedGate>
  );
}
