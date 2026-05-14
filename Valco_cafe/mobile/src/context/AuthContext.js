import React, { createContext, useContext, useEffect, useMemo, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { api, setAuthToken } from '../api/client';
import { useAppVariant } from '../appVariant';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const { authStorageKey } = useAppVariant();
  const [token, setToken] = useState('');
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let mounted = true;
    const bootstrap = async () => {
      try {
        const stored = await AsyncStorage.getItem(authStorageKey);
        if (stored) {
          if (mounted) setToken(stored);
          setAuthToken(stored);
          const { data } = await api.get('/auth/me');
          if (mounted) setUser(data || null);
        }
      } catch {
        await AsyncStorage.removeItem(authStorageKey);
        setAuthToken('');
        if (mounted) setToken('');
        if (mounted) setUser(null);
      } finally {
        if (mounted) setLoading(false);
      }
    };
    bootstrap();
    return () => {
      mounted = false;
    };
  }, [authStorageKey]);

  const login = async ({ email, password }) => {
    const payload = { email, password, device_name: 'mobile' };
    const { data } = await api.post('/auth/login', payload);
    const nextToken = data?.token || '';
    setAuthToken(nextToken);
    await AsyncStorage.setItem(authStorageKey, nextToken);
    setToken(nextToken);
    setUser(data?.user || null);
    return data;
  };

  const register = async ({ name, email, password, passwordConfirmation, phone, roleSlug }) => {
    const payload = {
      name,
      email,
      password,
      password_confirmation: passwordConfirmation,
      phone,
      role_slug: roleSlug || 'customer',
      device_name: 'mobile',
    };
    const { data } = await api.post('/auth/register', payload);
    const nextToken = data?.token || '';
    setAuthToken(nextToken);
    await AsyncStorage.setItem(authStorageKey, nextToken);
    setToken(nextToken);
    setUser(data?.user || null);
    return data;
  };

  const logout = async () => {
    try {
      await api.post('/auth/logout');
    } catch {
      // ignore logout errors
    }
    setAuthToken('');
    await AsyncStorage.removeItem(authStorageKey);
    setToken('');
    setUser(null);
  };

  const updateProfile = async ({
    name,
    phone,
    locationType,
    addressLine,
    addressCity,
    currentPassword,
    newPassword,
  }) => {
    const payload = {
      name,
      phone,
      location_type: locationType,
      address_line: addressLine,
      address_city: addressCity,
      current_password: currentPassword || undefined,
      new_password: newPassword || undefined,
    };
    const { data } = await api.patch('/auth/profile', payload);
    setUser(data || null);
    return data;
  };

  const profileComplete = Boolean(
    user?.name &&
      user?.phone &&
      user?.location_type &&
      user?.address_line &&
      user?.address_city,
  );

  const value = useMemo(
    () => ({
      token,
      user,
      loading,
      profileComplete,
      login,
      register,
      logout,
      updateProfile,
    }),
    [token, user, loading, profileComplete],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within AuthProvider');
  }
  return context;
}
