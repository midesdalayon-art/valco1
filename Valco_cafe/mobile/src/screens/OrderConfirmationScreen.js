import React from 'react';
import { Pressable, SafeAreaView, StyleSheet, Text, View } from 'react-native';

export default function OrderConfirmationScreen({ navigation, route }) {
  const order = route.params?.order;

  return (
    <SafeAreaView style={styles.screen}>
      <View style={styles.card}>
        <Text style={styles.title}>Order Confirmed</Text>
        <Text style={styles.subtitle}>Your order is being prepared.</Text>
        <View style={styles.details}>
          <Text style={styles.label}>Order Number</Text>
          <Text style={styles.value}>{order?.id || 'N/A'}</Text>
        </View>
        <Pressable style={styles.primaryBtn} onPress={() => navigation.popToTop()}>
          <Text style={styles.primaryBtnText}>Back to Menu</Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#0e0c0a',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 20,
  },
  card: {
    width: '100%',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    padding: 24,
    alignItems: 'center',
  },
  title: {
    color: '#e8dcc8',
    fontSize: 24,
    fontWeight: '700',
  },
  subtitle: {
    color: '#6b5d4a',
    marginTop: 8,
  },
  details: {
    marginTop: 20,
    alignItems: 'center',
  },
  label: {
    color: '#6b5d4a',
    textTransform: 'uppercase',
    letterSpacing: 2,
    fontSize: 11,
  },
  value: {
    color: '#c9922a',
    fontSize: 30,
    fontWeight: '700',
    marginTop: 6,
  },
  primaryBtn: {
    marginTop: 24,
    backgroundColor: '#c9922a',
    paddingVertical: 12,
    paddingHorizontal: 18,
    borderRadius: 14,
  },
  primaryBtnText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});
