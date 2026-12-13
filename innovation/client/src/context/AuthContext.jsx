import React, { createContext, useContext, useState, useEffect, useCallback } from 'react';
import { apiFetch, getStoredToken, getStoredUser, setStoredAuth, clearStoredAuth } from '../lib/api';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => getStoredUser());
  const [authModalOpen, setAuthModalOpen] = useState(false);
  const [authLoading, setAuthLoading] = useState(false);

  useEffect(() => {
    const token = getStoredToken();
    if (!token) return;
    apiFetch('/api/auth/me')
      .then((res) => {
        if (res.user) {
          setUser(res.user);
          setStoredAuth(token, res.user);
        }
      })
      .catch(() => {
        clearStoredAuth();
        setUser(null);
      });
  }, []);

  const login = useCallback(async ({ username, password, demoRole }) => {
    setAuthLoading(true);
    try {
      const res = await apiFetch('/api/auth/login', {
        method: 'POST',
        body: demoRole ? { demoRole } : { username, password },
      });
      setStoredAuth(res.token, res.user);
      setUser(res.user);
      setAuthModalOpen(false);
      return res.user;
    } finally {
      setAuthLoading(false);
    }
  }, []);

  const logout = useCallback(() => {
    clearStoredAuth();
    setUser(null);
  }, []);

  return (
    <AuthContext.Provider
      value={{
        user,
        login,
        logout,
        authLoading,
        authModalOpen,
        setAuthModalOpen,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
