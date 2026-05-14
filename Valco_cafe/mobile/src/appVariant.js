import React, { createContext, useContext } from 'react';

const VARIANT_CONFIG = {
  mixed: {
    variant: 'mixed',
    authStorageKey: 'valcocafe_token_mixed',
    navigationStateKey: 'valcocafe_navigation_state_mixed',
    loginTitle: 'ValcoCafe Sign In',
    loginSubtitle: 'Sign in to continue to your ValcoCafe experience.',
    registerTitle: 'Create Account',
    registerSubtitle: 'Set up your ValcoCafe account to continue.',
    registerRoleSlug: 'customer',
    registerLinkText: 'Create account',
    registerButtonText: 'Create Account',
    mismatchTitle: 'Wrong App',
    mismatchMessage: 'This account belongs in a different ValcoCafe app.',
  },
  customer: {
    variant: 'customer',
    authStorageKey: 'valcocafe_customer_token',
    navigationStateKey: 'valcocafe_customer_navigation_state',
    loginTitle: 'Customer Sign In',
    loginSubtitle: 'Browse the menu, track your orders, and manage your favorites.',
    registerTitle: 'Create Customer Account',
    registerSubtitle: 'Set up your customer account and start ordering from ValcoCafe.',
    registerRoleSlug: 'customer',
    registerLinkText: 'Create customer account',
    registerButtonText: 'Create Customer Account',
    mismatchTitle: 'Customer App Only',
    mismatchMessage: 'This app is only for customer accounts. Please use the rider app for rider access.',
  },
  rider: {
    variant: 'rider',
    authStorageKey: 'valcocafe_rider_token',
    navigationStateKey: 'valcocafe_rider_navigation_state',
    loginTitle: 'Rider Sign In',
    loginSubtitle: 'Access your delivery dashboard and active routes.',
    registerTitle: 'Create Rider Account',
    registerSubtitle: 'Set up your rider access and start receiving delivery tasks.',
    registerRoleSlug: 'delivery_rider',
    registerLinkText: 'Create rider account',
    registerButtonText: 'Create Rider Account',
    mismatchTitle: 'Rider App Only',
    mismatchMessage: 'This app is only for delivery rider accounts. Please use the customer app to place orders.',
  },
};

const AppVariantContext = createContext(VARIANT_CONFIG.mixed);

export function AppVariantProvider({ variant = 'mixed', children }) {
  return (
    <AppVariantContext.Provider value={VARIANT_CONFIG[variant] || VARIANT_CONFIG.mixed}>
      {children}
    </AppVariantContext.Provider>
  );
}

export function useAppVariant() {
  return useContext(AppVariantContext);
}

export function getAppVariantConfig(variant = 'mixed') {
  return VARIANT_CONFIG[variant] || VARIANT_CONFIG.mixed;
}
