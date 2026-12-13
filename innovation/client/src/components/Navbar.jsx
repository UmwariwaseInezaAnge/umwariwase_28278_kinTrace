import React, { useState } from 'react';
import { NavLink, Link } from 'react-router-dom';
import {
  Search,
  LayoutDashboard,
  Bell,
  CalendarClock,
  ShieldCheck,
  BarChart3,
  Layers,
  LogIn,
  LogOut,
  Menu,
  X,
  Database,
  HeartHandshake,
} from 'lucide-react';
import { useAuth } from '../context/AuthContext';

const navItems = [
  { to: '/', label: 'Find Someone', icon: Search, exact: true },
  { to: '/admin', label: 'Admin Portal', icon: LayoutDashboard },
  { to: '/notifications', label: 'Notifications', icon: Bell },
  { to: '/rules', label: 'Rules & Holidays', icon: CalendarClock },
  { to: '/audit', label: 'Audit & Security', icon: ShieldCheck },
  { to: '/analytics', label: 'Analytics', icon: BarChart3 },
  { to: '/showcase', label: 'Phases 0–VI', icon: Layers },
];

export default function Navbar() {
  const { user, logout, setAuthModalOpen } = useAuth();
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 border-b border-purple-100/90 bg-white/90 backdrop-blur-md">
      <div className="mx-auto flex max-w-7xl items-center justify-between px-4 py-3 sm:px-6 lg:px-8">
        <Link to="/" className="flex items-center gap-2.5 group">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-purple-700 to-violet-500 text-white shadow-md shadow-purple-700/20 transition-transform group-hover:scale-105">
            <HeartHandshake className="h-5 w-5" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <span className="font-display text-lg font-extrabold tracking-tight text-purple-950">
                KinTrace
              </span>
              <span className="hidden rounded-full bg-purple-100 px-2 py-0.5 text-[10px] font-bold uppercase tracking-wider text-purple-700 sm:inline-block">
                Oracle 21c XE
              </span>
            </div>
            <p className="text-[11px] font-medium text-slate-500 leading-none">
              Family Location &amp; Identification Support
            </p>
          </div>
        </Link>

        {/* Desktop Nav */}
        <nav className="hidden items-center gap-0.5 xl:flex">
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                end={item.exact}
                className={({ isActive }) =>
                  `flex items-center gap-1.5 whitespace-nowrap rounded-lg px-2.5 py-1.5 text-[11px] font-semibold transition-all ${
                    isActive
                      ? 'bg-purple-700 text-white shadow-sm shadow-purple-700/25'
                      : 'text-slate-600 hover:bg-purple-50 hover:text-purple-800'
                  }`
                }
              >
                <Icon className="h-3.5 w-3.5 shrink-0" />
                {item.label}
              </NavLink>
            );
          })}
        </nav>

        {/* Right Controls */}
        <div className="flex items-center gap-2 shrink-0">
          <div className="hidden items-center gap-1.5 rounded-full border border-emerald-200 bg-emerald-50/90 px-2.5 py-1 text-[10px] font-semibold text-emerald-700 2xl:flex">
            <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse" />
            <Database className="h-3 w-3" />
            <span>I_28278_KINTRACE_DB</span>
          </div>

          {user ? (
            <div className="flex items-center gap-2">
              <button
                onClick={() => setAuthModalOpen(true)}
                className="hidden sm:flex items-center gap-2 rounded-lg border border-purple-200 bg-purple-50 px-3 py-1.5 text-left transition hover:bg-purple-100"
                title="Switch Oracle RBAC Role"
              >
                <span className="h-2 w-2 rounded-full bg-purple-600" />
                <div className="leading-tight">
                  <div className="text-[11px] font-bold text-purple-950">{user.oracleUser}</div>
                  <div className="text-[10px] font-medium text-purple-600">{user.oracleRole}</div>
                </div>
              </button>
              <button
                onClick={logout}
                className="flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-2 text-xs font-semibold text-slate-600 transition hover:border-rose-200 hover:bg-rose-50 hover:text-rose-700"
                title="Sign out"
              >
                <LogOut className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">Sign Out</span>
              </button>
            </div>
          ) : (
            <button
              onClick={() => setAuthModalOpen(true)}
              className="flex items-center gap-1.5 rounded-lg bg-purple-700 px-3.5 py-2 text-xs font-semibold text-white shadow-sm shadow-purple-700/25 transition hover:bg-purple-800"
            >
              <LogIn className="h-3.5 w-3.5" />
              <span>Staff Portal</span>
            </button>
          )}

          <button
            onClick={() => setMobileOpen((v) => !v)}
            className="rounded-lg border border-purple-100 p-2 text-purple-900 hover:bg-purple-50 xl:hidden"
            aria-label="Toggle Menu"
          >
            {mobileOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </div>

      {/* Mobile & Tablet Nav */}
      {mobileOpen && (
        <div className="border-t border-purple-100 bg-white px-4 py-3 xl:hidden">
          <div className="grid grid-cols-2 gap-1.5 sm:grid-cols-4">
            {navItems.map((item) => {
              const Icon = item.icon;
              return (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.exact}
                  onClick={() => setMobileOpen(false)}
                  className={({ isActive }) =>
                    `flex items-center gap-2 rounded-lg px-3 py-2.5 text-xs font-semibold transition ${
                      isActive
                        ? 'bg-purple-700 text-white'
                        : 'bg-purple-50/50 text-slate-700 hover:bg-purple-100 hover:text-purple-900'
                    }`
                  }
                >
                  <Icon className="h-4 w-4" />
                  {item.label}
                </NavLink>
              );
            })}
          </div>
        </div>
      )}
    </header>
  );
}
