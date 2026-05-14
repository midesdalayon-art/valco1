import React from 'react';
import { SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useRider } from '../context/RiderContext';

function formatMoney(value) {
  return `PHP ${Number(value || 0).toFixed(2)}`;
}

function buildItemsLabel(items = []) {
  return items.map((item) => `${item.quantity}x ${item.name}`).join(', ');
}

export default function RiderHistoryScreen() {
  const { historyOrders } = useRider();

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Delivery History</Text>
          <Text style={styles.title}>Recent completed drops</Text>
          <Text style={styles.subtitle}>A clean history of the deliveries you already finished, including customer, items, and total amount.</Text>
        </View>

        <View style={styles.summaryCard}>
          <Text style={styles.summaryValue}>{historyOrders.length}</Text>
          <Text style={styles.summaryLabel}>Recent completed deliveries</Text>
        </View>

        {historyOrders.length === 0 ? (
          <View style={styles.emptyCard}>
            <Feather name="inbox" size={18} color="#8d7c68" />
            <Text style={styles.emptyTitle}>No delivery history yet</Text>
            <Text style={styles.emptyText}>Finished rider orders will appear here after they are marked delivered.</Text>
          </View>
        ) : (
          historyOrders.map((order) => (
            <View key={order.id} style={styles.historyCard}>
              <View style={styles.historyTop}>
                <View>
                  <Text style={styles.orderId}>{order.id}</Text>
                  <Text style={styles.customerName}>{order.customerName}</Text>
                </View>
                <View style={styles.badge}>
                  <Text style={styles.badgeText}>{order.status}</Text>
                </View>
              </View>

              <Text style={styles.addressText}>{order.deliveryAddress}</Text>
              <Text style={styles.itemsText}>{buildItemsLabel(order.items)}</Text>

              <View style={styles.metaRow}>
                <Text style={styles.metaText}>{order.paymentType}</Text>
                <Text style={styles.metaText}>{formatMoney(order.totalAmount)}</Text>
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
    paddingBottom: 32,
    gap: 14,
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
    lineHeight: 20,
    marginTop: 8,
  },
  summaryCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
  },
  summaryValue: {
    color: '#f5ebdc',
    fontSize: 24,
    fontWeight: '700',
  },
  summaryLabel: {
    color: '#8d7c68',
    marginTop: 6,
    fontSize: 12,
  },
  emptyCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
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
  historyCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    gap: 10,
  },
  historyTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
    alignItems: 'flex-start',
  },
  orderId: {
    color: '#8d7c68',
    fontSize: 11,
    textTransform: 'uppercase',
    letterSpacing: 1.4,
  },
  customerName: {
    color: '#f5ebdc',
    marginTop: 4,
    fontWeight: '700',
    fontSize: 16,
  },
  badge: {
    borderRadius: 999,
    borderWidth: 1,
    borderColor: 'rgba(132, 227, 139, 0.35)',
    backgroundColor: 'rgba(132, 227, 139, 0.14)',
    paddingHorizontal: 10,
    paddingVertical: 6,
  },
  badgeText: {
    color: '#84e38b',
    fontWeight: '700',
    fontSize: 12,
  },
  addressText: {
    color: '#d8cdbd',
    lineHeight: 20,
  },
  itemsText: {
    color: '#8d7c68',
    lineHeight: 20,
  },
  metaRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
  },
  metaText: {
    color: '#d8a548',
    fontWeight: '700',
    fontSize: 12,
  },
});
