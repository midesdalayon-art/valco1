import React, { useState } from 'react';
import { Linking, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useAuth } from '../context/AuthContext';
import { useRider } from '../context/RiderContext';
import { api } from '../api/client';

const STATUS_COLORS = {
  Pending: '#f4b45f',
  Accepted: '#65b7ff',
  'Picked Up': '#8ee48c',
  Delivered: '#7d7d7d',
};

function formatMoney(value) {
  return `PHP ${value.toFixed(2)}`;
}

function buildItemSummary(items) {
  return items.map((item) => `${item.quantity} ${item.name}`).join(', ');
}

function ActionButton({ label, icon, tone = 'dark', onPress, disabled = false }) {
  return (
    <Pressable
      style={[
        styles.actionBtn,
        tone === 'primary' ? styles.actionBtnPrimary : styles.actionBtnSecondary,
        disabled ? styles.actionBtnDisabled : null,
      ]}
      onPress={onPress}
      disabled={disabled}
    >
      <Feather name={icon} size={16} color={disabled ? '#7f7569' : tone === 'primary' ? '#0f110d' : '#e8dcc8'} />
      <Text style={[styles.actionBtnText, tone === 'primary' ? styles.actionBtnTextPrimary : null, disabled ? styles.actionBtnTextDisabled : null]}>{label}</Text>
    </Pressable>
  );
}

export default function RiderDashboardScreen() {
  const { user } = useAuth();
  const {
    online,
    setOnline,
    selectedOrder,
    orders,
    activeOrders,
    notifications,
    handleOrderAction,
    loadingOrders,
    ordersError,
    refreshOrders,
  } = useRider();

  const [proofRecipient, setProofRecipient] = useState('');
  const [proofNote, setProofNote] = useState('');
  const [locationUpdating, setLocationUpdating] = useState(false);

  const unreadCount = notifications.filter((item) => item.unread).length;
  const canAccept = Boolean(selectedOrder) && selectedOrder.status === 'Pending';
  const canDecline = Boolean(selectedOrder) && ['Pending', 'Accepted'].includes(selectedOrder.status);
  const canPickUp = Boolean(selectedOrder) && selectedOrder.status === 'Accepted';
  const canDeliver = Boolean(selectedOrder) && selectedOrder.status === 'Picked Up';

  const openSms = (phone) => {
    Linking.openURL(`sms:${phone}`);
  };

  const callCustomer = (phone) => {
    Linking.openURL(`tel:${phone}`);
  };

  const openMap = (order) => {
    const destination = encodeURIComponent(order.deliveryAddress);
    Linking.openURL(`https://www.google.com/maps/dir/?api=1&destination=${destination}`);
  };

  const sendTrackingPing = async () => {
    if (!selectedOrder?.backendId) return;

    setLocationUpdating(true);
    try {
      await api.post(`/orders/${selectedOrder.backendId}/tracking`, {
        status_label: selectedOrder.status,
        location_label: selectedOrder.status === 'Picked Up' ? 'Rider en route to customer' : 'ValcoCafe dispatch point',
      });
      await refreshOrders();
    } finally {
      setLocationUpdating(false);
    }
  };

  const deliverWithProof = async () => {
    if (!selectedOrder) return;

    await handleOrderAction(selectedOrder.id, 'delivered', {
      proof_of_delivery_note: proofNote || null,
      proof_of_delivery_recipient: proofRecipient || null,
    });
    setProofRecipient('');
    setProofNote('');
  };

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <View style={styles.heroRow}>
            <View style={styles.heroTextBlock}>
              <Text style={styles.eyebrow}>Rider Delivery</Text>
              <Text style={styles.heroTitle} numberOfLines={1} adjustsFontSizeToFit minimumFontScale={0.68}>
                {user?.name || 'Rider'} Dispatch
              </Text>
              <Text style={styles.heroSubtitle}>Track live drops, update status fast, and stay route-ready.</Text>
            </View>
            <Pressable style={[styles.togglePill, online ? styles.togglePillOnline : styles.togglePillOffline]} onPress={() => setOnline(!online)}>
              <View style={[styles.toggleDot, online ? styles.toggleDotOnline : styles.toggleDotOffline]} />
              <Text style={styles.toggleText}>{online ? 'Online' : 'Offline'}</Text>
            </Pressable>
          </View>

          <View style={styles.heroStats}>
            <View style={styles.heroStatCard}>
              <Text style={styles.heroStatValue}>{activeOrders.length}</Text>
              <Text style={styles.heroStatLabel}>Active orders</Text>
            </View>
            <View style={styles.heroStatCard}>
              <Text style={styles.heroStatValue}>{unreadCount}</Text>
              <Text style={styles.heroStatLabel}>New alerts</Text>
            </View>
            <View style={styles.heroStatCard}>
              <Text style={styles.heroStatValue}>{selectedOrder?.etaMinutes || 0}m</Text>
              <Text style={styles.heroStatLabel}>Nearest ETA</Text>
            </View>
          </View>
        </View>

        <View style={styles.syncCard}>
          <View>
            <Text style={styles.syncTitle}>{loadingOrders ? 'Syncing rider deliveries...' : 'Rider delivery data connected'}</Text>
            <Text style={styles.syncText}>
              {ordersError || 'Available, assigned, and completed deliveries are synced from the backend.'}
            </Text>
          </View>
          <Pressable style={styles.inlineBtn} onPress={refreshOrders}>
            <Text style={styles.inlineBtnText}>Refresh</Text>
          </Pressable>
        </View>

        {selectedOrder ? (
          <>
            <View style={styles.sectionHeader}>
              <Text style={styles.sectionTitle}>Order Dashboard</Text>
              <View style={[styles.statusBadge, { borderColor: STATUS_COLORS[selectedOrder.status] || '#2a2420' }]}>
                <Text style={[styles.statusText, { color: STATUS_COLORS[selectedOrder.status] || '#e8dcc8' }]}>
                  {selectedOrder.status}
                </Text>
              </View>
            </View>

            <View style={styles.orderCard}>
              <View style={styles.orderMetaRow}>
                <View>
                  <Text style={styles.orderId}>Order {selectedOrder.id}</Text>
                  <Text style={styles.customerName}>{selectedOrder.customerName}</Text>
                </View>
                <View style={styles.amountBadge}>
                  <Text style={styles.amountType}>{selectedOrder.paymentType}</Text>
                  <Text style={styles.amountValue}>{formatMoney(selectedOrder.totalAmount)}</Text>
                </View>
              </View>

              <View style={styles.infoRow}>
                <Feather name="map-pin" size={16} color="#d8a548" />
                <View style={styles.infoBody}>
                  <Text style={styles.infoLabel}>Delivery address</Text>
                  <Text style={styles.infoValue}>{selectedOrder.deliveryAddress}</Text>
                </View>
              </View>

              <View style={styles.infoRow}>
                <Feather name="shopping-bag" size={16} color="#d8a548" />
                <View style={styles.infoBody}>
                  <Text style={styles.infoLabel}>Order items</Text>
                  <Text style={styles.infoValue}>{buildItemSummary(selectedOrder.items)}</Text>
                </View>
              </View>

              <View style={styles.infoRow}>
                <Feather name="message-square" size={16} color="#d8a548" />
                <View style={styles.infoBody}>
                  <Text style={styles.infoLabel}>Customer note</Text>
                  <Text style={styles.infoValue}>{selectedOrder.customerMessage}</Text>
                </View>
              </View>

              <View style={styles.deliveryMetaRow}>
                <View style={styles.deliveryMetaCard}>
                  <Text style={styles.infoLabel}>Contactless</Text>
                  <Text style={styles.infoValue}>{selectedOrder.contactless ? 'Yes' : 'No'}</Text>
                </View>
                <View style={styles.deliveryMetaCard}>
                  <Text style={styles.infoLabel}>Tip</Text>
                  <Text style={styles.infoValue}>{formatMoney(selectedOrder.tipAmount || 0)}</Text>
                </View>
              </View>
            </View>

            <View style={styles.mapCard}>
              <View style={styles.sectionHeader}>
                <Text style={styles.sectionTitle}>Live Map / Navigation</Text>
                <Pressable style={styles.inlineBtn} onPress={() => openMap(selectedOrder)}>
                  <Text style={styles.inlineBtnText}>Open Maps</Text>
                </Pressable>
              </View>

              <View style={styles.mapCanvas}>
                <View style={styles.routeGlow} />
                <View style={styles.routeLine} />
                <View style={[styles.mapPin, styles.currentPin]}>
                  <Feather name="navigation" size={13} color="#0f110d" />
                </View>
                <View style={[styles.mapPin, styles.customerPin]}>
                  <Feather name="home" size={13} color="#0f110d" />
                </View>
                <View style={styles.mapLegend}>
                  <Text style={styles.mapLegendTitle}>Suggested route</Text>
                  <Text style={styles.mapLegendText}>
                    {selectedOrder.distanceKm} km - about {selectedOrder.etaMinutes} minutes
                  </Text>
                </View>
              </View>

              <View style={styles.locationGrid}>
                <View style={styles.locationCard}>
                  <Text style={styles.locationLabel}>Current location</Text>
                  <Text style={styles.locationValue}>{selectedOrder.currentLocationLabel}</Text>
                </View>
                <View style={styles.locationCard}>
                  <Text style={styles.locationLabel}>Customer location</Text>
                  <Text style={styles.locationValue}>{selectedOrder.customerLocationLabel}</Text>
                </View>
              </View>

              <Pressable style={[styles.inlineBtn, styles.trackingBtn]} onPress={sendTrackingPing} disabled={locationUpdating}>
                <Text style={styles.inlineBtnText}>{locationUpdating ? 'Updating...' : 'Send Live Tracking Update'}</Text>
              </Pressable>
            </View>

            <View style={styles.quickCard}>
              <View style={styles.sectionHeader}>
                <Text style={styles.sectionTitle}>Order Actions</Text>
                <Text style={styles.quickHint}>One tap updates</Text>
              </View>
              <View style={styles.actionsGrid}>
                <ActionButton label="Accept Order" icon="check" tone="primary" disabled={!canAccept} onPress={() => handleOrderAction(selectedOrder.id, 'accept')} />
                <ActionButton label="Decline Order" icon="x" disabled={!canDecline} onPress={() => handleOrderAction(selectedOrder.id, 'decline')} />
                <ActionButton label="Picked Up" icon="package" disabled={!canPickUp} onPress={() => handleOrderAction(selectedOrder.id, 'picked_up')} />
                <ActionButton label="Delivered" icon="send" disabled={!canDeliver} onPress={deliverWithProof} />
              </View>

              <View style={styles.proofCard}>
                <Text style={styles.infoLabel}>Proof of delivery</Text>
                <TextInput
                  style={styles.proofInput}
                  placeholder="Recipient name"
                  placeholderTextColor="#6b5d4a"
                  value={proofRecipient}
                  onChangeText={setProofRecipient}
                />
                <TextInput
                  style={[styles.proofInput, styles.proofTextarea]}
                  placeholder="Delivery note"
                  placeholderTextColor="#6b5d4a"
                  value={proofNote}
                  onChangeText={setProofNote}
                  multiline
                />
              </View>
            </View>

            <View style={styles.quickCard}>
              <View style={styles.sectionHeader}>
                <Text style={styles.sectionTitle}>Chat / Contact Customer</Text>
              </View>
              <View style={styles.contactGrid}>
                <Pressable style={styles.contactButton} onPress={() => openSms(selectedOrder.customerPhone)}>
                  <Feather name="message-circle" size={18} color="#d8a548" />
                  <Text style={styles.contactButtonText}>Message Customer</Text>
                </Pressable>
                <Pressable style={styles.contactButton} onPress={() => callCustomer(selectedOrder.customerPhone)}>
                  <Feather name="phone-call" size={18} color="#d8a548" />
                  <Text style={styles.contactButtonText}>Call Customer</Text>
                </Pressable>
              </View>
            </View>
          </>
        ) : null}

        <View style={styles.sectionHeader}>
          <Text style={styles.sectionTitle}>Order Queue</Text>
          <Text style={styles.quickHint}>Easy to scan</Text>
        </View>

        {orders.map((order) => (
          <View key={order.id} style={styles.queueCard}>
            <View style={styles.queueTopRow}>
              <View>
                <Text style={styles.queueId}>{order.id}</Text>
                <Text style={styles.queueCustomer}>{order.customerName}</Text>
              </View>
              <Text style={[styles.queueStatus, { color: STATUS_COLORS[order.status] || '#e8dcc8' }]}>{order.status}</Text>
            </View>
            <Text style={styles.queueAddress}>{order.deliveryAddress}</Text>
            <Text style={styles.queueItems}>{buildItemSummary(order.items)}</Text>
            <View style={styles.queueBottomRow}>
              <Text style={styles.queueMeta}>{order.paymentType} - {formatMoney(order.totalAmount)}</Text>
              <Text style={styles.queueMeta}>{order.etaMinutes ? `${order.etaMinutes} min ETA` : 'Completed'}</Text>
            </View>
          </View>
        ))}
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
    gap: 16,
  },
  heroCard: {
    backgroundColor: '#13110e',
    borderRadius: 24,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
  },
  heroRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'flex-start',
    gap: 16,
  },
  heroTextBlock: {
    flex: 1,
    minWidth: 0,
  },
  eyebrow: {
    color: '#7b6a55',
    letterSpacing: 2.4,
    textTransform: 'uppercase',
    fontSize: 11,
  },
  heroTitle: {
    color: '#f5ebdc',
    fontSize: 28,
    fontWeight: '700',
    marginTop: 6,
    flexShrink: 1,
  },
  heroSubtitle: {
    color: 'rgba(232, 220, 200, 0.72)',
    lineHeight: 20,
    marginTop: 8,
    maxWidth: 250,
  },
  togglePill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    paddingHorizontal: 14,
    paddingVertical: 10,
    borderRadius: 999,
    borderWidth: 1,
  },
  togglePillOnline: {
    backgroundColor: 'rgba(69, 131, 75, 0.18)',
    borderColor: 'rgba(131, 227, 139, 0.4)',
  },
  togglePillOffline: {
    backgroundColor: 'rgba(122, 54, 54, 0.16)',
    borderColor: 'rgba(255, 142, 142, 0.25)',
  },
  toggleDot: {
    width: 10,
    height: 10,
    borderRadius: 5,
  },
  toggleDotOnline: {
    backgroundColor: '#84e38b',
  },
  toggleDotOffline: {
    backgroundColor: '#ff8c8c',
  },
  toggleText: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  heroStats: {
    flexDirection: 'row',
    gap: 10,
    marginTop: 18,
  },
  syncCard: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
  },
  syncTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  syncText: {
    color: '#8d7c68',
    marginTop: 6,
    maxWidth: 250,
    lineHeight: 18,
  },
  heroStatCard: {
    flex: 1,
    backgroundColor: '#0f0d0b',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#201a16',
    padding: 14,
  },
  heroStatValue: {
    color: '#d8a548',
    fontSize: 24,
    fontWeight: '700',
  },
  heroStatLabel: {
    color: '#8d7c68',
    marginTop: 6,
    fontSize: 12,
  },
  sectionHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
  },
  sectionTitle: {
    color: '#f5ebdc',
    fontSize: 20,
    fontWeight: '700',
  },
  quickHint: {
    color: '#8d7c68',
    fontSize: 12,
  },
  statusBadge: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 999,
    borderWidth: 1,
    backgroundColor: '#13110e',
  },
  statusText: {
    fontWeight: '700',
    fontSize: 12,
  },
  orderCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    gap: 14,
  },
  orderMetaRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
  },
  orderId: {
    color: '#8d7c68',
    textTransform: 'uppercase',
    letterSpacing: 1.6,
    fontSize: 11,
  },
  customerName: {
    color: '#f5ebdc',
    fontSize: 24,
    fontWeight: '700',
    marginTop: 6,
  },
  amountBadge: {
    alignItems: 'flex-end',
  },
  amountType: {
    color: '#d8a548',
    fontWeight: '700',
  },
  amountValue: {
    color: '#f5ebdc',
    marginTop: 4,
    fontSize: 18,
    fontWeight: '700',
  },
  infoRow: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'flex-start',
  },
  infoBody: {
    flex: 1,
  },
  infoLabel: {
    color: '#8d7c68',
    fontSize: 12,
    marginBottom: 4,
  },
  infoValue: {
    color: '#f5ebdc',
    lineHeight: 20,
  },
  deliveryMetaRow: {
    flexDirection: 'row',
    gap: 10,
  },
  deliveryMetaCard: {
    flex: 1,
    backgroundColor: '#0f0d0b',
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#201a16',
    padding: 12,
  },
  mapCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    gap: 14,
  },
  inlineBtn: {
    backgroundColor: '#d8a548',
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 12,
  },
  trackingBtn: {
    alignSelf: 'flex-start',
  },
  inlineBtnText: {
    color: '#0f110d',
    fontWeight: '700',
  },
  mapCanvas: {
    height: 220,
    borderRadius: 20,
    overflow: 'hidden',
    backgroundColor: '#0e1413',
    borderWidth: 1,
    borderColor: '#27302d',
    position: 'relative',
  },
  routeGlow: {
    position: 'absolute',
    width: 180,
    height: 180,
    borderRadius: 90,
    backgroundColor: 'rgba(69, 206, 167, 0.12)',
    left: 24,
    top: 12,
  },
  routeLine: {
    position: 'absolute',
    left: 58,
    right: 70,
    top: 118,
    height: 4,
    borderRadius: 999,
    backgroundColor: '#59d3b0',
    transform: [{ rotate: '-12deg' }],
  },
  mapPin: {
    position: 'absolute',
    width: 34,
    height: 34,
    borderRadius: 17,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#d8a548',
  },
  currentPin: {
    left: 36,
    bottom: 48,
  },
  customerPin: {
    right: 36,
    top: 40,
  },
  mapLegend: {
    position: 'absolute',
    left: 14,
    right: 14,
    bottom: 14,
    backgroundColor: 'rgba(8, 10, 10, 0.85)',
    borderRadius: 14,
    padding: 12,
  },
  mapLegendTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  mapLegendText: {
    color: '#91a39d',
    marginTop: 4,
  },
  locationGrid: {
    flexDirection: 'row',
    gap: 10,
  },
  locationCard: {
    flex: 1,
    backgroundColor: '#0f0d0b',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#201a16',
    padding: 14,
  },
  locationLabel: {
    color: '#8d7c68',
    fontSize: 12,
  },
  locationValue: {
    color: '#f5ebdc',
    marginTop: 6,
    lineHeight: 18,
  },
  quickCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    gap: 14,
  },
  actionsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 10,
  },
  actionBtn: {
    minWidth: '47%',
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 12,
    paddingHorizontal: 14,
    borderRadius: 16,
    borderWidth: 1,
  },
  actionBtnPrimary: {
    backgroundColor: '#9edd76',
    borderColor: '#9edd76',
  },
  actionBtnSecondary: {
    backgroundColor: '#0f0d0b',
    borderColor: '#2a2420',
  },
  actionBtnDisabled: {
    opacity: 0.45,
  },
  actionBtnText: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  actionBtnTextPrimary: {
    color: '#0f110d',
  },
  actionBtnTextDisabled: {
    color: '#7f7569',
  },
  proofCard: {
    backgroundColor: '#0f0d0b',
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#201a16',
    padding: 12,
    gap: 10,
  },
  proofInput: {
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    color: '#f5ebdc',
    borderRadius: 12,
    paddingHorizontal: 12,
    paddingVertical: 10,
  },
  proofTextarea: {
    minHeight: 84,
    textAlignVertical: 'top',
  },
  contactGrid: {
    flexDirection: 'row',
    gap: 10,
  },
  contactButton: {
    flex: 1,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#0f0d0b',
    paddingVertical: 14,
    paddingHorizontal: 12,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  contactButtonText: {
    color: '#f5ebdc',
    fontWeight: '600',
  },
  queueCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    marginTop: 12,
  },
  queueTopRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
  },
  queueId: {
    color: '#8d7c68',
    fontSize: 11,
    textTransform: 'uppercase',
    letterSpacing: 1.6,
  },
  queueCustomer: {
    color: '#f5ebdc',
    fontSize: 18,
    fontWeight: '700',
    marginTop: 4,
  },
  queueStatus: {
    fontWeight: '700',
  },
  queueAddress: {
    color: '#d8cdbd',
    marginTop: 12,
    lineHeight: 20,
  },
  queueItems: {
    color: '#8d7c68',
    marginTop: 6,
    lineHeight: 18,
  },
  queueBottomRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginTop: 12,
    gap: 8,
  },
  queueMeta: {
    color: '#d8a548',
    fontSize: 12,
    fontWeight: '600',
  },
});
