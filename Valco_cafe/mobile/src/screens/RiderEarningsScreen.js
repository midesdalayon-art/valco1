import React from 'react';
import { SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useRider } from '../context/RiderContext';

function formatMoney(value) {
  return `PHP ${value.toFixed(2)}`;
}

function SummaryCard({ label, value, icon, tone = '#d8a548' }) {
  return (
    <View style={styles.summaryCard}>
      <View style={styles.summaryIcon}>
        <Feather name={icon} size={16} color={tone} />
      </View>
      <Text style={[styles.summaryValue, { color: tone }]}>{value}</Text>
      <Text style={styles.summaryLabel}>{label}</Text>
    </View>
  );
}

export default function RiderEarningsScreen() {
  const { todayDelivered, totalEarnings, totalTips } = useRider();

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Earnings & Summary</Text>
          <Text style={styles.title}>Today&apos;s rider performance</Text>
          <Text style={styles.subtitle}>A clean breakdown of completed drops, earnings, and tips for the current shift.</Text>
        </View>

        <View style={styles.summaryGrid}>
          <SummaryCard label="Completed today" value={todayDelivered.length} icon="check-circle" />
          <SummaryCard label="Delivery earnings" value={formatMoney(totalEarnings)} icon="credit-card" tone="#9edd76" />
          <SummaryCard label="Tips collected" value={formatMoney(totalTips)} icon="heart" tone="#65b7ff" />
        </View>

        <View style={styles.historyCard}>
          <View style={styles.sectionHeader}>
            <Text style={styles.historyTitle}>Completed orders</Text>
            <Text style={styles.historyHint}>{todayDelivered.length} today</Text>
          </View>

          {todayDelivered.length === 0 ? (
            <View style={styles.emptyState}>
              <Feather name="inbox" size={18} color="#8d7c68" />
              <Text style={styles.emptyTitle}>No completed deliveries yet</Text>
              <Text style={styles.emptyText}>Accepted and finished orders will appear here with earnings and payment type.</Text>
            </View>
          ) : (
            todayDelivered.map((order) => (
              <View key={order.id} style={styles.historyRow}>
                <View style={styles.orderCol}>
                  <Text style={styles.orderId}>{order.id}</Text>
                  <Text style={styles.customer}>{order.customerName}</Text>
                  <Text style={styles.meta}>{order.paymentType}</Text>
                </View>
                <View style={styles.amountCol}>
                  <Text style={styles.amount}>{formatMoney(order.totalAmount * 0.18)}</Text>
                  <Text style={styles.tipText}>Tip {formatMoney(order.tipAmount || 0)}</Text>
                </View>
              </View>
            ))
          )}
        </View>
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
    gap: 16,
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
    letterSpacing: 2.4,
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
  summaryGrid: {
    gap: 12,
  },
  summaryCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
  },
  summaryIcon: {
    width: 38,
    height: 38,
    borderRadius: 14,
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#201a16',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 12,
  },
  summaryValue: {
    fontSize: 28,
    fontWeight: '700',
  },
  summaryLabel: {
    color: '#d8cdbd',
    marginTop: 8,
  },
  historyCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
  },
  sectionHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
    marginBottom: 12,
  },
  historyTitle: {
    color: '#f5ebdc',
    fontSize: 20,
    fontWeight: '700',
  },
  historyHint: {
    color: '#8d7c68',
    fontSize: 12,
  },
  emptyState: {
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#201a16',
    backgroundColor: '#0f0d0b',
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
  historyRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: 14,
    borderTopWidth: 1,
    borderTopColor: '#221d18',
  },
  orderCol: {
    flex: 1,
    paddingRight: 12,
  },
  orderId: {
    color: '#8d7c68',
    fontSize: 11,
    textTransform: 'uppercase',
    letterSpacing: 1.4,
  },
  customer: {
    color: '#f5ebdc',
    marginTop: 4,
    fontWeight: '700',
  },
  meta: {
    color: '#8d7c68',
    marginTop: 6,
    fontSize: 12,
  },
  amountCol: {
    alignItems: 'flex-end',
  },
  amount: {
    color: '#d8a548',
    fontWeight: '700',
  },
  tipText: {
    color: '#8d7c68',
    marginTop: 6,
    fontSize: 12,
  },
});
