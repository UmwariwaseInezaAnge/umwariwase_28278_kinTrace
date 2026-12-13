import React, { useState, useEffect } from 'react';
import { Shield, Lock, UserCheck, X, KeyRound, Eye, Crown, AlertCircle } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { apiFetch } from '../lib/api';

const roleMeta = {
  admin: {
    icon: UserCheck,
    badge: 'bg-purple-100 text-purple-800 border-purple-200',
    accent: 'hover:border-purple-400 hover:bg-purple-50/70',
  },
  auditor: {
    icon: Eye,
    badge: 'bg-indigo-100 text-indigo-800 border-indigo-200',
    accent: 'hover:border-indigo-400 hover:bg-indigo-50/70',
  },
  owner: {
    icon: Crown,
    badge: 'bg-violet-100 text-violet-900 border-violet-300',
    accent: 'hover:border-violet-500 hover:bg-violet-50/70',
  },
};

export default function AuthModal() {
  const { authModalOpen, setAuthModalOpen, login, authLoading, user } = useAuth();
  const [roles, setRoles] = useState([]);
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');

  useEffect(() => {
    if (!authModalOpen) return;
    setError('');
    apiFetch('/api/auth/roles')
      .then((res) => setRoles(res.roles || []))
      .catch(() => setRoles([]));
  }, [authModalOpen]);

  if (!authModalOpen) return null;

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    try {
      await login({ username, password });
      setUsername('');
      setPassword('');
    } catch (err) {
      setError(err.message);
    }
  };

  const handleRoleQuickSignIn = async (roleKey) => {
    setError('');
    try {
      await login({ demoRole: roleKey });
    } catch (err) {
      setError(err.message);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-purple-950/55 p-4 backdrop-blur-sm">
      <div className="relative w-full max-w-2xl overflow-hidden rounded-2xl border border-purple-200 bg-white shadow-2xl">
        {/* Header */}
        <div className="kt-purple-banner px-6 py-5 text-white">
          <button
            onClick={() => setAuthModalOpen(false)}
            className="absolute right-4 top-4 rounded-lg bg-white/10 p-1.5 text-white/90 transition hover:bg-white/20"
            aria-label="Close"
          >
            <X className="h-5 w-5" />
          </button>
          <div className="flex items-center gap-3">
            <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-white/15 backdrop-blur">
              <Shield className="h-6 w-6 text-purple-100" />
            </div>
            <div>
              <h2 className="font-display text-xl font-bold">
                {user ? 'Switch Staff RBAC Session' : 'KinTrace Institutional Portal Sign-In'}
              </h2>
              <p className="text-xs text-purple-100/90">
                Backed by Oracle Phase VI Least-Privilege Roles (KT_ADMIN_ROLE, KT_AUDITOR_ROLE, DBA Owner)
              </p>
            </div>
          </div>
        </div>

        <div className="p-6 space-y-6 max-h-[82vh] overflow-y-auto">
          {error && (
            <div className="flex items-start gap-2.5 rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-xs font-medium text-rose-800">
              <AlertCircle className="h-4 w-4 shrink-0 mt-0.5 text-rose-600" />
              <span>{error}</span>
            </div>
          )}

          {/* Quick Role Evaluation Cards */}
          <div>
            <div className="mb-3 flex items-center justify-between">
              <h3 className="text-xs font-bold uppercase tracking-wider text-purple-800">
                Local Academic Role Evaluation (One-Click Least-Privilege Session)
              </h3>
              <span className="rounded-full bg-purple-50 px-2.5 py-0.5 text-[11px] font-semibold text-purple-700 border border-purple-200">
                Server-Side JWT Auth
              </span>
            </div>
            <div className="grid gap-3 sm:grid-cols-3">
              {roles.map((r) => {
                const meta = roleMeta[r.role] || roleMeta.admin;
                const Icon = meta.icon;
                const active = user?.role === r.role;
                return (
                  <button
                    key={r.role}
                    type="button"
                    disabled={authLoading}
                    onClick={() => handleRoleQuickSignIn(r.role)}
                    className={`flex flex-col items-start rounded-xl border p-3.5 text-left transition ${
                      active
                        ? 'border-purple-600 bg-purple-50 ring-2 ring-purple-200'
                        : `border-slate-200 bg-white ${meta.accent}`
                    }`}
                  >
                    <div className="mb-2 flex w-full items-center justify-between">
                      <div className="rounded-lg bg-purple-100/80 p-2 text-purple-700">
                        <Icon className="h-4 w-4" />
                      </div>
                      <span className={`rounded-full border px-2 py-0.5 text-[10px] font-bold ${meta.badge}`}>
                        {r.oracleUser}
                      </span>
                    </div>
                    <div className="text-sm font-bold text-slate-900">{r.displayName}</div>
                    <p className="mt-1 text-[11px] leading-relaxed text-slate-500">{r.description}</p>
                    <div className="mt-3 text-[11px] font-bold text-purple-700">
                      {active ? 'Currently Active ✓' : 'Sign in with this role →'}
                    </div>
                  </button>
                );
              })}
            </div>
          </div>

          <div className="relative flex items-center">
            <div className="flex-grow border-t border-purple-100" />
            <span className="mx-3 text-[11px] font-semibold uppercase tracking-wider text-slate-400">
              Or sign in with credentials
            </span>
            <div className="flex-grow border-t border-purple-100" />
          </div>

          <form onSubmit={handleSubmit} className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">Staff Username</label>
              <div className="relative">
                <KeyRound className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-purple-400" />
                <input
                  type="text"
                  value={username}
                  onChange={(e) => setUsername(e.target.value)}
                  placeholder="e.g. kt_employee1 or kt_auditor"
                  className="w-full rounded-xl border border-purple-200 bg-purple-50/30 py-2 pl-9 pr-3 text-sm outline-none transition focus:border-purple-600 focus:bg-white focus:ring-2 focus:ring-purple-200"
                />
              </div>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-700">Portal Password</label>
              <div className="relative">
                <Lock className="pointer-events-none absolute left-3 top-2.5 h-4 w-4 text-purple-400" />
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Enter portal password"
                  className="w-full rounded-xl border border-purple-200 bg-purple-50/30 py-2 pl-9 pr-3 text-sm outline-none transition focus:border-purple-600 focus:bg-white focus:ring-2 focus:ring-purple-200"
                />
              </div>
            </div>
            <div className="sm:col-span-2 flex items-center justify-between pt-1">
              <p className="text-[11px] text-slate-500">
                Public visitors never need an account — use <strong>Find Someone</strong> directly.
              </p>
              <button
                type="submit"
                disabled={authLoading || !username || !password}
                className="rounded-xl bg-purple-700 px-5 py-2 text-xs font-bold text-white shadow-sm transition hover:bg-purple-800 disabled:opacity-50"
              >
                {authLoading ? 'Signing in...' : 'Sign In'}
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>
  );
}
