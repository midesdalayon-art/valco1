import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { ActivityIndicator, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { api } from '../api/client';

function formatMoney(value) {
  return `PHP ${Number(value || 0).toFixed(2)}`;
}

function formatStatus(order) {
  if (order?.delivery_status === 'picked_up') return 'Out for delivery';
  if (order?.delivery_status === 'accepted') return 'Rider assigned';
  if (order?.delivery_status === 'delivered' || order?.status === 'completed') return 'Delivered';
  if (order?.status === 'ready') return 'Ready for rider';
  if (order?.status === 'preparing') return 'Preparing';
  if (order?.status === 'paid') return 'Paid';
  return 'Pending';
}

function buildItemsLabel(items = []) {
  return items.map((item) => `${item.quantity}x ${item.menu_item?.name || 'Item'}`).join(', ');
}

export default function CustomerHistoryScreen({ navigation }) {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadOrders = useCallback(async () => {
    setLoading(true);
    setError('');

    try {
      const { data } = await api.get('/orders/history');
      setOrders(Array.isArray(data) ? data : []);
    } catch (requestError) {
      setError(requestError?.response?.data?.message || 'Could not load your recent purchases.');
      setOrders([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadOrders();
  }, [loadOrders]);

  const recentCompleted = useMemo(
    () => orders.filter((order) => order.status === 'completed').length,
    [orders],
  );

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <Pressable style={styles.backButton} onPress={() => navigation.goBack()}>
          <Feather name="arrow-left" size={16} color="#f5ebdc" />
          <Text style={styles.backButtonText}>Back</Text>
        </Pressable>

        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Purchase History</Text>
          <Text style={styles.title}>Your recent orders</Text>
          <Text style={styles.subtitle}>Track what you recently purchased, revisit completed orders, and reopen orders still in progress.</Text>
        </View>

        <View style={styles.summaryRow}>
          <View style={styles.summaryCard}>
            <Text style={styles.summaryValue}>{orders.length}</Text>
            <Text style={styles.summaryLabel}>Recent purchases</Text>
          </View>
          <View style={styles.summaryCard}>
            <Text style={styles.summaryValue}>{recentCompleted}</Text>
            <Text style={styles.summaryLabel}>Completed orders</Text>
          </View>
        </View>

        <Pressable style={styles.refreshBtn} onPress={loadOrders}>
          <Feather name="refresh-cw" size={14} color="#0e0c0a" />
          <Text style={styles.refreshText}>Refresh History</Text>
        </Pressable>

        {loading ? (
          <View style={styles.stateCard}>
            <ActivityIndicator color="#c9922a" />
            <Text style={styles.stateText}>Loading your recent purchases...</Text>
          </View>
        ) : error ? (
          <View style={styles.stateCard}>
            <Text style={styles.stateText}>{error}</Text>
          </View>
        ) : orders.length === 0 ? (
          <View style={styles.stateCard}>
            <Feather name="inbox" size={18} color="#8d7c68" />
            <Text style={styles.stateTitle}>No orders yet</Text>
            <Text style={styles.stateText}>Once you place an order online, it will appear here with its latest delivery status.</Text>
          </View>
        ) : (
          orders.map((order) => (
            <Pressable
              key={order.id}
              style={styles.orderCard}
              onPress={() => navigation.navigate('OrderTracking', { order })}
            >
              <View style={styles.orderTop}>
                <View>
                  <Text style={styles.orderNumber}>{order.order_number || `#${order.id}`}</Text>
                  <Text style={styles.orderDate}>{new Date(order.created_at).toLocaleString('en-PH', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' })}</Text>
                </View>
                <View style={styles.statusBadge}>
                  <Text style={styles.statusText}>{formatStatus(order)}</Text>
                </View>
              </View>

              <Text style={styles.itemsText}>{buildItemsLabel(order.items || []) || 'No item details available'}</Text>

              <View style={styles.orderMetaRow}>
                <Text style={styles.metaText}>{formatMoney(order.total)}</Text>
                <Text style={styles.metaText}>{order.rider?.name || 'No rider assigned yet'}</Text>
              </View>
            </Pressable>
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
  backButtonText: {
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
    lineHeight: 20,
    marginTop: 8,
  },
  summaryRow: {
    flexDirection: 'row',
    gap: 10,
  },
  summaryCard: {
    flex: 1,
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
  refreshBtn: {
    alignSelf: 'flex-start',
    borderRadius: 999,
    backgroundColor: '#c9922a',
    paddingHorizontal: 12,
    paddingVertical: 8,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  refreshText: {
    color: '#0e0c0a',
    fontWeight: '700',
    fontSize: 12,
  },
  stateCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    alignItems: 'center',
    gap: 8,
  },
  stateTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  stateText: {
    color: '#8d7c68',
    textAlign: 'center',
    lineHeight: 20,
  },
  orderCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    gap: 10,
  },
  orderTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
    alignItems: 'flex-start',
  },
  orderNumber: {
    color: '#f5ebdc',
    fontWeight: '700',
    fontSize: 16,
  },
  orderDate: {
    color: '#8d7c68',
    marginTop: 4,
    fontSize: 12,
  },
  statusBadge: {
    borderRadius: 999,
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    backgroundColor: 'rgba(201, 146, 42, 0.12)',
    paddingHorizontal: 10,
    paddingVertical: 6,
  },
  statusText: {
    color: '#d8a548',
    fontWeight: '700',
    fontSize: 12,
  },
  itemsText: {
    color: '#d8cdbd',
    lineHeight: 20,
  },
  orderMetaRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
  },
  metaText: {
    color: '#8d7c68',
    fontSize: 12,
  },
});
