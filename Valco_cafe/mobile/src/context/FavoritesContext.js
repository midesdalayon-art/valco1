import React, { createContext, useContext, useEffect, useMemo, useReducer, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';

const FavoritesContext = createContext(null);
const STORAGE_KEY = 'valcocafe_favorites';

function favoritesReducer(state, action) {
  switch (action.type) {
    case 'HYDRATE':
      return { ...state, items: Array.isArray(action.payload) ? action.payload : [] };
    case 'TOGGLE_ITEM': {
      const exists = state.items.some((item) => item.id === action.payload.id);
      return {
        ...state,
        items: exists
          ? state.items.filter((item) => item.id !== action.payload.id)
          : [...state.items, action.payload],
      };
    }
    case 'REMOVE_ITEM':
      return { ...state, items: state.items.filter((item) => item.id !== action.payload) };
    default:
      return state;
  }
}

export function FavoritesProvider({ children }) {
  const [state, dispatch] = useReducer(favoritesReducer, { items: [] });
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    let mounted = true;

    const bootstrap = async () => {
      try {
        const stored = await AsyncStorage.getItem(STORAGE_KEY);
        if (stored && mounted) {
          dispatch({ type: 'HYDRATE', payload: JSON.parse(stored) });
        }
      } catch {
        // ignore favorites hydration issues
      } finally {
        if (mounted) setHydrated(true);
      }
    };

    bootstrap();

    return () => {
      mounted = false;
    };
  }, []);

  useEffect(() => {
    if (!hydrated) return;
    AsyncStorage.setItem(STORAGE_KEY, JSON.stringify(state.items)).catch(() => {
      // ignore favorites persistence issues
    });
  }, [hydrated, state.items]);

  const value = useMemo(
    () => ({
      items: state.items,
      count: state.items.length,
      toggleFavorite: (item) => dispatch({ type: 'TOGGLE_ITEM', payload: item }),
      removeFavorite: (id) => dispatch({ type: 'REMOVE_ITEM', payload: id }),
      isFavorite: (id) => state.items.some((item) => item.id === id),
    }),
    [state.items],
  );

  return <FavoritesContext.Provider value={value}>{children}</FavoritesContext.Provider>;
}

export function useFavorites() {
  const context = useContext(FavoritesContext);
  if (!context) {
    throw new Error('useFavorites must be used within FavoritesProvider');
  }
  return context;
}
