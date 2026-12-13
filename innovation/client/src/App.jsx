import React from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider } from './context/AuthContext';
import Navbar from './components/Navbar';
import AuthModal from './components/AuthModal';
import GeminiAssistant from './components/GeminiAssistant';
import LandingPage from './pages/LandingPage';
import AdminDashboard from './pages/AdminDashboard';
import NotificationsPage from './pages/NotificationsPage';
import RulesHolidaysPage from './pages/RulesHolidaysPage';
import AuditSecurityPage from './pages/AuditSecurityPage';
import AnalyticsPage from './pages/AnalyticsPage';
import PhasesShowcasePage from './pages/PhasesShowcasePage';

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <div className="flex min-h-screen flex-col bg-[#FAF8FF]">
          <Navbar />
          <main className="flex-1">
            <Routes>
              <Route path="/" element={<LandingPage />} />
              <Route path="/admin" element={<AdminDashboard />} />
              <Route path="/notifications" element={<NotificationsPage />} />
              <Route path="/rules" element={<RulesHolidaysPage />} />
              <Route path="/audit" element={<AuditSecurityPage />} />
              <Route path="/analytics" element={<AnalyticsPage />} />
              <Route path="/showcase" element={<PhasesShowcasePage />} />
              <Route path="*" element={<Navigate to="/" replace />} />
            </Routes>
          </main>

          <footer className="border-t border-purple-100 bg-white py-6">
            <div className="mx-auto flex max-w-7xl flex-col items-center justify-between gap-2 px-4 text-xs text-slate-500 sm:flex-row sm:px-6 lg:px-8">
              <div>
                <strong className="text-purple-950">KinTrace</strong> · Deceased Persons Identification &amp; Family Location Support System
              </div>
              <div>
                Umwariwase Ineza Ange (28278) · AUCA INSY 8311 · Oracle 21c XE (<code className="font-mono text-purple-700">I_28278_KINTRACE_DB</code>)
              </div>
            </div>
          </footer>

          <AuthModal />
          <GeminiAssistant />
        </div>
      </BrowserRouter>
    </AuthProvider>
  );
}
