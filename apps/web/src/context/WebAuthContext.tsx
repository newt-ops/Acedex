'use client';

import React, { createContext, useContext, useEffect, useState, useCallback } from 'react';
import {
  WebAuthUser,
  getStoredWebTokens,
  getStoredWebUser,
  setStoredWebSession,
  webApi,
} from '../lib/web-api';
import { normalizePhoneE164 } from '../lib/format-store';

interface WebAuthContextValue {
  user: WebAuthUser | null;
  loading: boolean;
  isAuthenticated: boolean;
  isAdmin: boolean;
  loginWithPhone: (phone: string, pin: string) => Promise<WebAuthUser>;
  logout: () => Promise<void>;
  refreshProfile: () => Promise<void>;
}

const WebAuthContext = createContext<WebAuthContextValue | undefined>(undefined);

export function WebAuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<WebAuthUser | null>(null);
  const [loading, setLoading] = useState(true);

  const refreshProfile = useCallback(async () => {
    const { accessToken } = getStoredWebTokens();
    if (!accessToken) {
      setUser(null);
      return;
    }
    try {
      const me = await webApi.getMe();
      setUser(me);
      const tokens = getStoredWebTokens();
      if (tokens.accessToken && tokens.refreshToken) {
        setStoredWebSession(me, {
          accessToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
        });
      }
    } catch {
      setUser(null);
      setStoredWebSession(null, null);
    }
  }, []);

  useEffect(() => {
    const cached = getStoredWebUser();
    const { accessToken } = getStoredWebTokens();
    if (cached && accessToken) {
      setUser(cached);
      refreshProfile().finally(() => setLoading(false));
    } else {
      setLoading(false);
    }
  }, [refreshProfile]);

  const loginWithPhone = async (phone: string, pin: string): Promise<WebAuthUser> => {
    const normalized = normalizePhoneE164(phone);
    const data = await webApi.loginPhone(normalized, pin.trim());
    setStoredWebSession(data.user, data.tokens);
    setUser(data.user);
    return data.user;
  };

  const logout = async () => {
    const { refreshToken } = getStoredWebTokens();
    await webApi.logout(refreshToken);
    setStoredWebSession(null, null);
    setUser(null);
  };

  const userRoles = user?.roles?.length ? user.roles : user?.role ? [user.role] : [];
  const isAdmin = userRoles.includes('admin') || userRoles.includes('super_admin');

  return (
    <WebAuthContext.Provider
      value={{
        user,
        loading,
        isAuthenticated: Boolean(user),
        isAdmin,
        loginWithPhone,
        logout,
        refreshProfile,
      }}
    >
      {children}
    </WebAuthContext.Provider>
  );
}

export function useWebAuth() {
  const ctx = useContext(WebAuthContext);
  if (!ctx) {
    throw new Error('useWebAuth must be used within WebAuthProvider');
  }
  return ctx;
}
