import React from 'react';
import { ShieldAlert, Lock, LogIn } from 'lucide-react';
import { useAuth } from '../context/AuthContext';

export default function ProtectedGate({ allowedRoles, title, subtitle, children }) {
  const { user, setAuthModalOpen } = useAuth();

  if (!user) {
    return (
      <div className="mx-auto max-w-3xl px-4 py-16">
        <div className="kt-card overflow-hidden rounded-3xl">
          <div className="kt-purple-banner px-8 py-7 text-white">
            <div className="flex items-center gap-3">
              <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-white/15">
                <Lock className="h-6 w-6 text-purple-100" />
              </div>
              <div>
                <h1 className="font-display text-2xl font-bold">{title}</h1>
                <p className="text-sm text-purple-100/90">{subtitle}</p>
              </div>
            </div>
          </div>
          <div className="p-8 space-y-5">
            <p className="text-sm leading-relaxed text-slate-600">
              This section displays protected institutional data from Oracle PDB{' '}
              <code className="rounded bg-purple-50 px-1.5 py-0.5 font-mono text-xs text-purple-800">
                I_28278_KINTRACE_DB
              </code>
              . In accordance with Phase VI Least-Privilege Access Control, please sign in with an authorized
              institutional role.
            </p>
            <div className="flex flex-wrap items-center gap-2 text-xs">
              <span className="font-semibold text-slate-500">Accepted roles:</span>
              {allowedRoles.map((r) => (
                <span
                  key={r}
                  className="rounded-full border border-purple-200 bg-purple-50 px-3 py-1 font-bold uppercase text-purple-800"
                >
                  {r === 'admin' ? 'KT_ADMIN_ROLE' : r === 'auditor' ? 'KT_AUDITOR_ROLE' : 'DBA OWNER'}
                </span>
              ))}
            </div>
            <button
              onClick={() => setAuthModalOpen(true)}
              className="inline-flex items-center gap-2 rounded-xl bg-purple-700 px-6 py-3 text-sm font-bold text-white shadow-md shadow-purple-700/25 transition hover:bg-purple-800"
            >
              <LogIn className="h-4 w-4" />
              Sign In to Institutional Portal
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (allowedRoles && !allowedRoles.includes(user.role)) {
    return (
      <div className="mx-auto max-w-3xl px-4 py-16">
        <div className="kt-card rounded-3xl p-8">
          <div className="flex items-start gap-4">
            <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-amber-100 text-amber-700">
              <ShieldAlert className="h-6 w-6" />
            </div>
            <div className="space-y-3">
              <h2 className="font-display text-xl font-bold text-slate-900">
                Least-Privilege Access Boundary Enforced
              </h2>
              <p className="text-sm text-slate-600">
                You are currently signed in as <strong>{user.oracleUser}</strong> ({user.oracleRole}).
                Oracle Phase VI RBAC separates duties so this role cannot access <strong>{title}</strong>.
              </p>
              <div className="flex flex-wrap gap-2 text-xs">
                <span className="text-slate-500 font-semibold">Switch to:</span>
                {allowedRoles.map((r) => (
                  <span key={r} className="rounded-full bg-purple-100 px-3 py-1 font-bold text-purple-800">
                    {r === 'admin' ? 'KT_EMPLOYEE1 (Admin)' : r === 'auditor' ? 'KT_AUDITOR (Auditor)' : 'UMWARIWASE_ADMIN (Owner)'}
                  </span>
                ))}
              </div>
              <button
                onClick={() => setAuthModalOpen(true)}
                className="inline-flex items-center gap-2 rounded-xl bg-purple-700 px-5 py-2.5 text-xs font-bold text-white transition hover:bg-purple-800"
              >
                Switch Role Session
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return children;
}
