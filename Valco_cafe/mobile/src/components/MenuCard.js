import React from 'react';
import { Feather } from '@expo/vector-icons';
import { Image, Pressable, StyleSheet, Text, View } from 'react-native';

const formatCurrency = (value) =>
  `PHP ${Number(value || 0).toLocaleString('en-PH', { minimumFractionDigits: 2 })}`;

export default function MenuCard({ item, onAdd, isFavorite, onToggleFavorite }) {
  return (
    <View style={styles.card}>
      <View style={styles.media}>
        <Pressable style={styles.favoriteBtn} onPress={onToggleFavorite}>
          <Feather name="heart" size={16} color={isFavorite ? '#fff4e4' : '#d8a548'} fill={isFavorite ? '#d8a548' : 'none'} />
        </Pressable>
        {item.image_url ? (
          <Image source={{ uri: item.image_url }} style={styles.image} />
        ) : (
          <Text style={styles.fallback}>{item.name?.charAt(0) || 'V'}</Text>
        )}
      </View>
      <View style={styles.body}>
        <View style={styles.categoryPill}>
          <Text style={styles.categoryText}>{item.category?.name || 'Menu Item'}</Text>
        </View>
        <Text style={styles.title}>{item.name}</Text>
        <Text style={styles.price}>{formatCurrency(item.price)}</Text>
        {item.description ? <Text style={styles.desc}>{item.description}</Text> : null}
        <Pressable style={styles.button} onPress={onAdd}>
          <Text style={styles.buttonText}>Add to Cart</Text>
        </Pressable>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  card: {
    flex: 1,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.06)',
    backgroundColor: '#14110f',
    overflow: 'hidden',
    marginBottom: 12,
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 12,
    shadowOffset: { width: 0, height: 6 },
    elevation: 6,
    minHeight: 300,
  },
  media: {
    height: 132,
    backgroundColor: '#1e1a15',
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  favoriteBtn: {
    position: 'absolute',
    top: 10,
    right: 10,
    zIndex: 2,
    width: 34,
    height: 34,
    borderRadius: 17,
    backgroundColor: 'rgba(20, 17, 15, 0.82)',
    borderWidth: 1,
    borderColor: 'rgba(216, 165, 72, 0.24)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  image: {
    width: '100%',
    height: '100%',
  },
  fallback: {
    fontSize: 34,
    color: '#c9922a',
    fontFamily: 'serif',
  },
  body: {
    padding: 12,
    gap: 5,
    flex: 1,
  },
  categoryPill: {
    alignSelf: 'flex-start',
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 999,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
  },
  categoryText: {
    color: '#e8dcc8',
    textTransform: 'uppercase',
    letterSpacing: 1.2,
    fontSize: 10,
    fontWeight: '600',
  },
  title: {
    fontSize: 18,
    color: '#e8dcc8',
    fontWeight: '600',
  },
  price: {
    marginTop: 2,
    color: '#c9922a',
    fontWeight: '700',
  },
  desc: {
    marginTop: 2,
    color: '#6b5d4a',
    lineHeight: 18,
    fontSize: 12,
    flexGrow: 1,
  },
  button: {
    marginTop: 'auto',
    backgroundColor: '#c9922a',
    borderRadius: 12,
    paddingVertical: 10,
    alignItems: 'center',
  },
  buttonText: {
    color: '#0e0c0a',
    fontWeight: '700',
    fontSize: 12,
  },
});
