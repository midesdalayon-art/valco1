import React, { useEffect, useMemo, useState } from 'react';
import { ActivityIndicator, FlatList, Image, Pressable, SafeAreaView, StyleSheet, Text, TextInput, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { api } from '../api/client';
import MenuCard from '../components/MenuCard';
import { useCart } from '../context/CartContext';
import { useAuth } from '../context/AuthContext';
import { useFavorites } from '../context/FavoritesContext';

const DRINK_SLUGS = ['coffee', 'tea', 'drink', 'drinks'];

export default function MenuScreen({ navigation, route }) {
  const { addItem, count, total } = useCart();
  const { user } = useAuth();
  const { isFavorite, toggleFavorite } = useFavorites();
  const [menu, setMenu] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [search, setSearch] = useState('');

  const tabName = route?.name || 'Food';
  const isDrinkTab = tabName === 'Coffee';
  const isSearchTab = tabName === 'Search';

  useEffect(() => {
    let mounted = true;
    api.get('/menu')
      .then((response) => {
        const available = (response.data || []).filter((item) => item.is_available);
        if (mounted) setMenu(available);
      })
      .catch(() => {
        if (mounted) setError('Could not load menu.');
      })
      .finally(() => {
        if (mounted) setLoading(false);
      });

    return () => {
      mounted = false;
    };
  }, []);

  const filteredMenu = useMemo(() => {
    let result = [...menu];

    if (isDrinkTab) {
      result = result.filter((item) => DRINK_SLUGS.includes(item.category?.slug));
    } else if (!isSearchTab) {
      result = result.filter((item) => !DRINK_SLUGS.includes(item.category?.slug));
    }

    if (isSearchTab && search.trim()) {
      const keyword = search.trim().toLowerCase();
      result = result.filter((item) =>
        [item.name, item.description, item.category?.name]
          .filter(Boolean)
          .some((value) => value.toLowerCase().includes(keyword)),
      );
    }

    return result;
  }, [isDrinkTab, isSearchTab, menu, search]);

  const screenTitle = isSearchTab ? 'Search Menu' : isDrinkTab ? 'ValcoCafe Drinks' : 'ValcoCafe Food';
  const screenSubtitle = isSearchTab
    ? 'Search across food and drink in one place.'
    : isDrinkTab
      ? `Hello, ${user?.name || 'customer'}. Browse coffee, tea, and cafe drinks.`
      : `Hello, ${user?.name || 'customer'}. Browse coffee and food.`;

  return (
    <SafeAreaView style={styles.screen}>
      <View style={styles.header}>
        <View style={styles.headerRow}>
          <View style={styles.headerBrand}>
            <Image source={require('../assets/valcologo.png')} style={styles.logo} />
            <View>
              <Text style={styles.title}>{screenTitle}</Text>
            </View>
          </View>
        </View>
        <Text style={styles.subtitle}>{screenSubtitle}</Text>
        {isSearchTab ? (
          <View style={styles.searchWrap}>
            <Feather name="search" size={16} color="#8d7c68" />
            <TextInput
              style={styles.searchInput}
              placeholder="Search food, drinks, or category"
              placeholderTextColor="#6b5d4a"
              value={search}
              onChangeText={setSearch}
            />
          </View>
        ) : null}
      </View>

      {loading ? (
        <View style={styles.stateBox}>
          <ActivityIndicator color="#c9922a" />
          <Text style={styles.stateText}>Loading menu...</Text>
        </View>
      ) : error ? (
        <View style={styles.stateBox}>
          <Text style={styles.stateText}>{error}</Text>
        </View>
      ) : (
        <FlatList
          data={filteredMenu}
          numColumns={2}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={styles.list}
          columnWrapperStyle={styles.listRow}
          ListEmptyComponent={(
            <View style={styles.emptyState}>
              <Feather name="inbox" size={18} color="#8d7c68" />
              <Text style={styles.emptyTitle}>No items here yet</Text>
              <Text style={styles.emptyText}>
                {isDrinkTab ? 'No drinks matched this view.' : isSearchTab ? 'No menu items matched your search.' : 'No food items matched this view.'}
              </Text>
            </View>
          )}
          renderItem={({ item }) => (
            <View style={styles.menuColumn}>
              <MenuCard
                item={item}
                onAdd={() => addItem(item)}
                isFavorite={isFavorite(item.id)}
                onToggleFavorite={() => toggleFavorite(item)}
              />
            </View>
          )}
        />
      )}

      {count > 0 && (
        <Pressable style={styles.cartBar} onPress={() => navigation.navigate('Cart')}>
          <View>
            <Text style={styles.cartLabel}>Ready to checkout?</Text>
            <Text style={styles.cartMeta}>{count} items | PHP {total.toFixed(2)}</Text>
          </View>
          <Text style={styles.cartBtn}>View Cart</Text>
        </Pressable>
      )}
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#0b0908',
  },
  header: {
    paddingHorizontal: 20,
    paddingTop: 18,
    paddingBottom: 12,
    backgroundColor: '#0e0c0a',
    borderBottomWidth: 1,
    borderBottomColor: 'rgba(255,255,255,0.06)',
  },
  headerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 12,
  },
  headerBrand: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  title: {
    color: '#e8dcc8',
    fontSize: 30,
    fontWeight: '700',
  },
  subtitle: {
    color: 'rgba(232, 220, 200, 0.7)',
    marginTop: 8,
    lineHeight: 20,
  },
  logo: {
    width: 44,
    height: 44,
    borderRadius: 12,
  },
  searchWrap: {
    marginTop: 12,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    paddingHorizontal: 14,
    paddingVertical: 10,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
  },
  searchInput: {
    flex: 1,
    color: '#e8dcc8',
  },
  list: {
    padding: 16,
    paddingBottom: 220,
  },
  listRow: {
    gap: 12,
  },
  menuColumn: {
    flex: 1,
  },
  stateBox: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stateText: {
    marginTop: 10,
    color: '#c9922a',
  },
  emptyState: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    alignItems: 'center',
    gap: 8,
  },
  emptyTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  emptyText: {
    color: '#8d7c68',
    textAlign: 'center',
    lineHeight: 20,
  },
  cartBar: {
    position: 'absolute',
    left: 16,
    right: 16,
    bottom: 108,
    backgroundColor: 'rgba(16, 12, 9, 0.98)',
    borderRadius: 16,
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.4)',
    padding: 14,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 6 },
    elevation: 6,
    zIndex: 20,
  },
  cartLabel: {
    color: 'rgba(232, 220, 200, 0.6)',
    fontSize: 11,
    textTransform: 'uppercase',
    letterSpacing: 2,
  },
  cartMeta: {
    color: '#f4e0bf',
    fontWeight: '600',
    marginTop: 4,
  },
  cartBtn: {
    backgroundColor: '#c9922a',
    color: '#0e0c0a',
    paddingVertical: 8,
    paddingHorizontal: 14,
    borderRadius: 12,
    fontWeight: '700',
  },
});
