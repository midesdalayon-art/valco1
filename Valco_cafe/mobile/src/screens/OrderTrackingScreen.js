import React, { useEffect, useMemo, useState } from 'react';
import { Alert, Linking, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { api } from '../api/client';
import GoogleMapEmbed from '../components/GoogleMapEmbed';

const progressSteps = [0, 1, 2, 3];

function getProgressIndex(stage) {
  switch (stage) {
    case 'pending':
      return 0;
    case 'preparing':
      return 1;
    case 'ready_for_rider':
    case 'accepted':
      return 2;
    case 'picked_up':
    case 'completed':
      return 3;
    default:
      return 1;
  }
}

function getCustomerStage(order) {
  if (!order) return 'pending';

  if (order.delivery_status === 'picked_up') {
    return 'picked_up';
  }

  if (order.delivery_status === 'accepted') {
    return 'accepted';
  }

  if (order.status === 'completed' || order.delivery_status === 'delivered') {
    return 'completed';
  }

  if (order.status === 'ready') {
    return 'ready_for_rider';
  }

  if (['paid', 'preparing'].includes(order.status)) {
    return 'preparing';
  }

  return 'pending';
}

function getCustomerStatusLabel(stage) {
  switch (stage) {
    case 'pending':
      return 'Pending payment';
    case 'preparing':
      return 'Preparing order';
    case 'ready_for_rider':
      return 'Ready for rider';
    case 'accepted':
      return 'Rider assigned';
    case 'picked_up':
      return 'Out for delivery';
    case 'completed':
      return 'Delivered';
    default:
      return 'Preparing order';
  }
}

function getStageHint(stage, riderName) {
  switch (stage) {
    case 'pending':
      return 'Waiting for payment confirmation';
    case 'preparing':
      return 'Your order is being prepared at ValcoCafe';
    case 'ready_for_rider':
      return 'Your order is packed and waiting for rider dispatch';
    case 'accepted':
      return `${riderName} accepted your order and is heading to the cafe`;
    case 'picked_up':
      return `${riderName} picked up your order and is on the way`;
    case 'completed':
      return 'The rider marked your order as delivered';
    default:
      return 'Preparing at ValcoCafe';
  }
}

function getLocationLabel(order, riderName) {
  if (order?.latest_delivery_tracking?.location_label) {
    return order.latest_delivery_tracking.location_label;
  }

  switch (getCustomerStage(order)) {
    case 'pending':
      return 'Waiting for payment confirmation';
    case 'preparing':
      return 'Preparing at ValcoCafe';
    case 'ready_for_rider':
      return 'Ready at ValcoCafe for rider dispatch';
    case 'accepted':
      return `${riderName} accepted your order`;
    case 'picked_up':
      return `${riderName} is on the way`;
    case 'completed':
      return 'Delivered to your location';
    default:
      return 'Preparing at ValcoCafe';
  }
}

function getConfirmationState(order) {
  if (!order) {
    return {
      tone: 'neutral',
      title: 'Waiting for rider',
      message: 'Your order is still being prepared and assigned for delivery.',
    };
  }

  if (order.customer_reported_delivery_issue_at) {
    return {
      tone: 'warning',
      title: 'Delivery issue reported',
      message: 'We saved your delivery concern and the team can follow up on it.',
    };
  }

  if (order.customer_confirmed_delivery_at) {
    return {
      tone: 'success',
      title: 'Delivery confirmed',
      message: 'You already verified that the order arrived successfully.',
    };
  }

  if (order.delivery_status === 'delivered' || order.status === 'completed') {
    return {
      tone: 'action',
      title: 'Please confirm receipt',
      message: 'The rider marked this order as delivered. Confirm once you have received it.',
    };
  }

  if (order.delivery_status === 'picked_up') {
    return {
      tone: 'action',
      title: 'Order is on the way',
      message: 'Your rider has picked up the order and is heading to your location.',
    };
  }

  if (order.delivery_status === 'accepted') {
    return {
      tone: 'action',
      title: 'Rider assigned',
      message: 'A rider accepted your order and will pick it up from ValcoCafe soon.',
    };
  }

  if (order.status === 'ready') {
    return {
      tone: 'neutral',
      title: 'Waiting for rider',
      message: 'Your order is ready and queued for rider dispatch.',
    };
  }

  return {
    tone: 'neutral',
    title: 'Preparing your order',
    message: 'ValcoCafe is still preparing your order before dispatch.',
  };
}

export default function OrderTrackingScreen({ navigation, route }) {
  const initialOrder = route.params?.order;
  const [order, setOrder] = useState(initialOrder);
  const [trackingHint, setTrackingHint] = useState('');
  const [confirmingDelivery, setConfirmingDelivery] = useState(false);

  const payment = order?.payments?.[0] || order?.payment || null;
  const riderName = order?.rider?.name || 'Waiting for rider assignment';
  const customerStage = useMemo(() => getCustomerStage(order), [order]);
  const etaMinutes = Number(order?.eta_minutes || (customerStage === 'picked_up' ? 18 : 36));
  const statusLabel = getCustomerStatusLabel(customerStage);
  const paymentLabel = payment?.method === 'e_wallet' ? 'GCash' : (payment?.method || 'Cash');
  const latestLocation = getLocationLabel(order, riderName);
  const stageHint = getStageHint(customerStage, riderName);
  const progressIndex = getProgressIndex(customerStage);
  const canContactRider = Boolean(order?.rider?.phone);
  const deliveryAddress = order?.delivery_address || 'Valencia City';
  const mapQuery = customerStage === 'picked_up' || customerStage === 'completed'
    ? (latestLocation || deliveryAddress)
    : deliveryAddress;
  const customerConfirmed = Boolean(order?.customer_confirmed_delivery_at);
  const customerReportedIssue = Boolean(order?.customer_reported_delivery_issue_at);
  const canConfirmDelivery = customerStage === 'completed' && !customerConfirmed && !customerReportedIssue;
  const canReportProblem = customerStage === 'completed' && !customerConfirmed && !customerReportedIssue;
  const confirmationState = useMemo(() => getConfirmationState(order), [order]);

  const contactRider = () => {
    if (!order?.rider?.phone) return;
    Linking.openURL(`tel:${order.rider.phone}`);
  };

  const openTrackingMap = async () => {
    const locationQuery = encodeURIComponent(mapQuery);

    try {
      await Linking.openURL(`https://www.google.com/maps/search/?api=1&query=${locationQuery}`);
    } catch {
      setTrackingHint('Unable to open Google Maps right now.');
    }
  };

  const confirmDelivery = async () => {
    if (!initialOrder?.id || confirmingDelivery || !canConfirmDelivery) return;

    setConfirmingDelivery(true);
    try {
      const { data } = await api.patch(`/orders/${initialOrder.id}/confirm-delivery`);
      setOrder(data || order);
      Alert.alert('Delivery confirmed', 'Thanks for confirming that your order arrived successfully.');
    } catch (error) {
      Alert.alert(
        'Confirmation failed',
        error?.response?.data?.message || 'We could not save your delivery confirmation right now.',
      );
    } finally {
      setConfirmingDelivery(false);
    }
  };

  const reportDeliveryProblem = async () => {
    if (!initialOrder?.id || !canReportProblem) return;

    try {
      const { data } = await api.patch(`/orders/${initialOrder.id}/report-delivery-issue`);
      setOrder(data || order);
      Alert.alert('Issue reported', 'Your delivery concern has been recorded for follow-up.');
    } catch (error) {
      Alert.alert(
        'Report failed',
        error?.response?.data?.message || 'We could not save your delivery concern right now.',
      );
    }
  };

  const confirmationToneStyles = useMemo(() => {
    switch (confirmationState.tone) {
      case 'success':
        return {
          card: styles.confirmationCardSuccess,
          icon: styles.confirmationIconSuccess,
        };
      case 'warning':
        return {
          card: styles.confirmationCardWarning,
          icon: styles.confirmationIconWarning,
        };
      case 'action':
        return {
          card: styles.confirmationCardAction,
          icon: styles.confirmationIconAction,
        };
      default:
        return {
          card: null,
          icon: null,
        };
    }
  }, [confirmationState.tone]);

  useEffect(() => {
    if (!initialOrder?.id) return undefined;

    let cancelled = false;

    const loadOrder = async () => {
      try {
        const { data } = await api.get(`/orders/${initialOrder.id}`);
        if (!cancelled) {
          setOrder(data || initialOrder);
          setTrackingHint('');
        }
      } catch {
        if (!cancelled) {
          setTrackingHint('Showing the latest saved tracking snapshot.');
        }
      }
    };

    loadOrder();
    const timer = setInterval(loadOrder, 10000);

    return () => {
      cancelled = true;
      clearInterval(timer);
    };
  }, [initialOrder]);

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.topBar}>
          <Pressable style={styles.backBtn} onPress={() => navigation.popToTop()}>
            <Feather name="arrow-left" size={18} color="#e8dcc8" />
          </Pressable>
          <Text style={styles.topTitle}>Your Order</Text>
          <Pressable style={styles.helpBtn}>
            <Text style={styles.helpText}>Help</Text>
          </Pressable>
        </View>

        <View style={styles.etaCard}>
          <View style={styles.etaHeader}>
            <Text style={styles.etaLabel}>Estimated delivery time</Text>
            <Pressable style={styles.mapLinkBtn} onPress={openTrackingMap}>
              <Feather name="map-pin" size={14} color="#0e0c0a" />
              <Text style={styles.mapLinkText}>Open Map</Text>
            </Pressable>
          </View>
          <Text style={styles.etaValue}>{etaMinutes} min</Text>

          <View style={styles.mapPreviewWrap}>
            <GoogleMapEmbed address={mapQuery} height={170} />
            <View style={styles.mapStatusPill}>
              <Feather
                name={customerStage === 'completed' ? 'check-circle' : customerStage === 'picked_up' ? 'navigation' : 'map-pin'}
                size={14}
                color="#0e0c0a"
              />
              <Text style={styles.mapStatusText}>{statusLabel}</Text>
            </View>
          </View>

          <View style={styles.progressRow}>
            {progressSteps.map((step, index) => (
              <View key={step} style={[styles.progressDot, index <= progressIndex && styles.progressDotActive]} />
            ))}
          </View>
          <Text style={styles.statusHeadline}>{stageHint}</Text>
          <Text style={styles.statusText}>{trackingHint || `Latest update: ${latestLocation}`}</Text>
        </View>

        <Pressable style={styles.contactCard} onPress={contactRider} disabled={!canContactRider}>
          <View style={styles.contactIcon}>
            <Feather name="message-circle" size={20} color="#c9922a" />
          </View>
          <View style={{ flex: 1 }}>
            <Text style={styles.contactTitle}>Contact the rider</Text>
            <Text style={styles.contactSub}>{riderName}</Text>
          </View>
          <Feather name="chevron-right" size={18} color="#6b5d4a" />
        </Pressable>

        <View style={styles.detailsCard}>
          <Text style={styles.sectionTitle}>Order Details</Text>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Your order from:</Text>
            <Text style={styles.detailValue}>ValcoCafe - Valencia City</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Order number:</Text>
            <Text style={styles.detailValue}>#{order?.id || '---'}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Status:</Text>
            <Text style={styles.detailValue}>{statusLabel}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Latest location:</Text>
            <Text style={styles.detailValue}>{latestLocation}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Payment:</Text>
            <Text style={styles.detailValue}>{paymentLabel}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Customer verification:</Text>
            <Text style={styles.detailValue}>{customerConfirmed ? 'Confirmed received' : 'Awaiting your confirmation'}</Text>
          </View>
        </View>

        <View style={[styles.confirmationCard, confirmationToneStyles.card]}>
          <View style={styles.confirmationHeader}>
            <View style={[styles.confirmationIcon, confirmationToneStyles.icon]}>
              <Feather
                name={customerReportedIssue ? 'alert-triangle' : customerConfirmed ? 'check-circle' : canConfirmDelivery ? 'package' : 'clock'}
                size={18}
                color="#c9922a"
              />
            </View>
            <View style={{ flex: 1 }}>
              <Text style={styles.confirmationTitle}>{confirmationState.title}</Text>
              <Text style={styles.confirmationText}>{confirmationState.message}</Text>
            </View>
          </View>
        </View>

        {canConfirmDelivery ? (
          <Pressable style={[styles.primaryBtn, styles.confirmBtn]} onPress={confirmDelivery} disabled={confirmingDelivery}>
            <Text style={styles.primaryBtnText}>{confirmingDelivery ? 'Confirming...' : 'Confirm Delivery Received'}</Text>
          </Pressable>
        ) : null}

        {canReportProblem ? (
          <Pressable style={styles.secondaryBtn} onPress={reportDeliveryProblem}>
            <Text style={styles.secondaryBtnText}>Report Delivery Problem</Text>
          </Pressable>
        ) : null}

        <Pressable style={styles.primaryBtn} onPress={() => navigation.popToTop()}>
          <Text style={styles.primaryBtnText}>Back to Menu</Text>
        </Pressable>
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
    padding: 20,
    paddingBottom: 32,
    maxWidth: 560,
    alignSelf: 'center',
    width: '100%',
  },
  topBar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 18,
  },
  backBtn: {
    width: 36,
    height: 36,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: '#2a2420',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#13110e',
  },
  topTitle: {
    color: '#e8dcc8',
    fontSize: 18,
    fontWeight: '700',
  },
  helpBtn: {
    paddingHorizontal: 10,
    paddingVertical: 6,
  },
  helpText: {
    color: '#c9922a',
    fontWeight: '600',
  },
  etaCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 20,
    alignItems: 'center',
    marginBottom: 16,
  },
  etaHeader: {
    width: '100%',
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
  },
  etaLabel: {
    color: '#6b5d4a',
    marginBottom: 6,
  },
  mapLinkBtn: {
    borderRadius: 999,
    backgroundColor: '#c9922a',
    paddingHorizontal: 10,
    paddingVertical: 7,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  mapLinkText: {
    color: '#0e0c0a',
    fontWeight: '700',
    fontSize: 12,
  },
  etaValue: {
    color: '#e8dcc8',
    fontSize: 36,
    fontWeight: '700',
  },
  mapPreviewWrap: {
    width: '100%',
    marginTop: 18,
    marginBottom: 16,
    position: 'relative',
  },
  mapStatusPill: {
    position: 'absolute',
    right: 12,
    top: 12,
    borderRadius: 999,
    backgroundColor: '#c9922a',
    paddingHorizontal: 10,
    paddingVertical: 7,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  mapStatusText: {
    color: '#0e0c0a',
    fontWeight: '700',
    fontSize: 12,
  },
  progressRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    marginBottom: 12,
  },
  progressDot: {
    width: 32,
    height: 6,
    borderRadius: 999,
    backgroundColor: '#2a2420',
  },
  progressDotActive: {
    backgroundColor: '#c9922a',
  },
  statusHeadline: {
    color: '#e8dcc8',
    textAlign: 'center',
    fontWeight: '700',
    lineHeight: 20,
    marginBottom: 8,
  },
  statusText: {
    color: '#6b5d4a',
    textAlign: 'center',
  },
  contactCard: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginBottom: 16,
  },
  contactIcon: {
    width: 44,
    height: 44,
    borderRadius: 16,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  contactTitle: {
    color: '#e8dcc8',
    fontWeight: '600',
  },
  contactSub: {
    color: '#6b5d4a',
    marginTop: 4,
    fontSize: 12,
  },
  detailsCard: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    marginBottom: 20,
  },
  confirmationCard: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    marginBottom: 12,
  },
  confirmationHeader: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'flex-start',
  },
  confirmationIcon: {
    width: 42,
    height: 42,
    borderRadius: 14,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  confirmationTitle: {
    color: '#e8dcc8',
    fontWeight: '700',
    marginBottom: 6,
  },
  confirmationText: {
    color: '#8d7c68',
    lineHeight: 20,
  },
  confirmationCardSuccess: {
    borderColor: 'rgba(132, 227, 139, 0.35)',
    backgroundColor: 'rgba(31, 57, 35, 0.28)',
  },
  confirmationIconSuccess: {
    backgroundColor: 'rgba(132, 227, 139, 0.14)',
  },
  confirmationCardWarning: {
    borderColor: 'rgba(248, 191, 122, 0.35)',
    backgroundColor: 'rgba(79, 52, 20, 0.3)',
  },
  confirmationIconWarning: {
    backgroundColor: 'rgba(248, 191, 122, 0.14)',
  },
  confirmationCardAction: {
    borderColor: 'rgba(201, 146, 42, 0.35)',
    backgroundColor: 'rgba(201, 146, 42, 0.08)',
  },
  confirmationIconAction: {
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
  },
  sectionTitle: {
    color: '#e8dcc8',
    fontSize: 18,
    fontWeight: '700',
    marginBottom: 12,
  },
  detailRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  detailLabel: {
    color: '#6b5d4a',
    flex: 1,
  },
  detailValue: {
    color: '#e8dcc8',
    fontWeight: '600',
    flex: 1,
    textAlign: 'right',
  },
  primaryBtn: {
    backgroundColor: '#c9922a',
    borderRadius: 14,
    paddingVertical: 12,
    alignItems: 'center',
  },
  confirmBtn: {
    marginBottom: 12,
  },
  secondaryBtn: {
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#6b3636',
    backgroundColor: '#311616',
    paddingVertical: 12,
    alignItems: 'center',
    marginBottom: 12,
  },
  secondaryBtnText: {
    color: '#f7c8c8',
    fontWeight: '700',
  },
  primaryBtnText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});
