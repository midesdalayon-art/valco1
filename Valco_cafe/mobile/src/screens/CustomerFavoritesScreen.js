import React from 'react';
import { Image, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useCart } from '../context/CartContext';
import { useFavorites } from '../context/FavoritesContext';

const formatCurrency = (value) =>
  `PHP ${Number(value || 0).toLocaleString('en-PH', { minimumFractionDigits: 2 })}`;

export default function CustomerFavoritesScreen({ navigation }) {
  const { items, removeFavorite } = useFavorites();
  const { addItem } = useCart();

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <Pressable style={styles.backButton} onPress={() => navigation.goBack()}>
          <Feather name="arrow-left" size={16} color="#f5ebdc" />
          <Text style={styles.backText}>Back</Text>
        </Pressable>

        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Favorites</Text>
          <Text style={styles.title}>Your saved picks</Text>
          <Text style={styles.subtitle}>Keep your go-to drinks and meals here for faster ordering.</Text>
        </View>

        {!items.length ? (
          <View style={styles.emptyCard}>
            <Feather name="heart" size={20} color="#d8a548" />
            <Text style={styles.emptyTitle}>No favorites yet</Text>
            <Text style={styles.emptySubtitle}>Tap the heart on any menu item and it will show up here.</Text>
          </View>
        ) : (
          items.map((item) => (
            <View key={item.id} style={styles.favoriteCard}>
              <View style={styles.favoriteTop}>
                <View style={styles.imageWrap}>
                  {item.image_url ? (
                    <Image source={{ uri: item.image_url }} style={styles.image} />
                  ) : (
                    <Text style={styles.fallback}>{item.name?.charAt(0) || 'V'}</Text>
                  )}
                </View>
                <View style={styles.favoriteInfo}>
                  <Text style={styles.itemName}>{item.name}</Text>
                  <Text style={styles.itemPrice}>{formatCurrency(item.price)}</Text>
                  <Text style={styles.itemMeta}>{item.category?.name || 'Menu item'}</Text>
                </View>
              </View>

              <View style={styles.actionsRow}>
                <Pressable style={styles.secondaryBtn} onPress={() => removeFavorite(item.id)}>
                  <Text style={styles.secondaryBtnText}>Remove</Text>
                </Pressable>
                <Pressable style={styles.primaryBtn} onPress={() => addItem(item)}>
                  <Text style={styles.primaryBtnText}>Add to Cart</Text>
                </Pressable>
              </View>
            </View>
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#0b0908',
  },
  container: {
    padding: 18,
    paddingBottom: 36,
    gap: 14,
  },
  backButton: {
    alignSelf: 'flex-start',
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    backgroundColor: '#13110e',
    borderRadius: 999,
    borderWidth: 1,
    borderColor: '#2a2420',
    paddingHorizontal: 12,
    paddingVertical: 9,
  },
  backText: {
    color: '#f5ebdc',
    fontWeight: '700',
    fontSize: 12,
  },
  heroCard: {
    backgroundColor: '#13110e',
    borderRadius: 24,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
  },
  eyebrow: {
    color: '#7b6a55',
    letterSpacing: 2.2,
    textTransform: 'uppercase',
    fontSize: 11,
  },
  title: {
    color: '#f5ebdc',
    fontSize: 28,
    fontWeight: '700',
    marginTop: 8,
  },
  subtitle: {
    color: '#8d7c68',
    marginTop: 8,
    lineHeight: 20,
  },
  emptyCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 20,
    alignItems: 'center',
    gap: 8,
  },
  emptyTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  emptySubtitle: {
    color: '#8d7c68',
    textAlign: 'center',
    lineHeight: 20,
  },
  favoriteCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    gap: 14,
  },
  favoriteTop: {
    flexDirection: 'row',
    gap: 12,
  },
  imageWrap: {
    width: 68,
    height: 68,
    borderRadius: 16,
    backgroundColor: '#1e1a15',
    overflow: 'hidden',
    alignItems: 'center',
    justifyContent: 'center',
  },
  image: {
    width: '100%',
    height: '100%',
  },
  fallback: {
    color: '#d8a548',
    fontSize: 24,
    fontWeight: '700',
  },
  favoriteInfo: {
    flex: 1,
    justifyContent: 'center',
  },
  itemName: {
    color: '#f5ebdc',
    fontSize: 18,
    fontWeight: '700',
  },
  itemPrice: {
    color: '#d8a548',
    fontWeight: '700',
    marginTop: 4,
  },
  itemMeta: {
    color: '#8d7c68',
    marginTop: 4,
  },
  actionsRow: {
    flexDirection: 'row',
    gap: 10,
  },
  secondaryBtn: {
    flex: 1,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#3a3026',
    paddingVertical: 12,
    alignItems: 'center',
    backgroundColor: '#1a1511',
  },
  secondaryBtnText: {
    color: '#e8dcc8',
    fontWeight: '700',
  },
  primaryBtn: {
    flex: 1,
    borderRadius: 14,
    paddingVertical: 12,
    alignItems: 'center',
    backgroundColor: '#c9922a',
  },
  primaryBtnText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});
