import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { api } from '../api/client';
import { useAuth } from './AuthContext';
import { initialNotifications, initialOrders } from '../riderData';

const RiderContext = createContext(null);

const FALLBACK_ORDERS = initialOrders.map((order) => ({
  ...order,
  source: 'fallback',
}));

function toCurrencyNumber(value) {
  return Number.parseFloat(value ?? 0) || 0;
}

function mapBackendStatus(status) {
  switch (status) {
    case 'completed':
      return 'Delivered';
    case 'paid':
    case 'preparing':
      return 'Accepted';
    case 'pending':
    case 'ready':
    default:
      return 'Pending';
  }
}

function mapQueueOrder(order) {
  const payment = order.payments?.[0] || null;
  const user = order.user || null;
  const customerName = user?.name || order.guest_name || 'Walk-in Customer';
  const fallbackAddress = [user?.address_line, user?.address_city || 'Valencia City'].filter(Boolean).join(', ');
  const deliveryAddress = order.delivery_address || fallbackAddress || 'Customer address not yet set';
  const items = (order.items || []).map((item) => ({
    name: item.menu_item?.name || 'Menu item',
    quantity: Number(item.quantity || 0),
  }));
  const instructionBits = [];

  if (order.instructions) {
    instructionBits.push(order.instructions);
  }

  if (order.contactless) {
    instructionBits.push('Contactless delivery requested.');
  }

  const deliveryStatus = order.delivery_status || null;
  let riderStatus = mapBackendStatus(order.status);

  if (deliveryStatus === 'accepted') {
    riderStatus = 'Accepted';
  }

  if (deliveryStatus === 'picked_up') {
    riderStatus = 'Picked Up';
  }

  if (deliveryStatus === 'delivered' || order.status === 'completed') {
    riderStatus = 'Delivered';
  }

  return {
    backendId: order.id,
    id: order.order_number || `VC-${order.id}`,
    customerName,
    customerPhone: user?.phone || order.guest_phone || 'N/A',
    deliveryAddress,
    customerLocationLabel: deliveryAddress !== 'Customer address not yet set' ? 'Customer pin - saved delivery address' : 'Customer pin - address pending',
    currentLocationLabel: order.status === 'ready' ? 'ValcoCafe Hub - ready for dispatch' : 'ValcoCafe Hub - queue in progress',
    distanceKm: order.status === 'ready' ? 1.2 : 2.1,
    etaMinutes: order.status === 'ready' ? 10 : 18,
    paymentType: payment?.status === 'paid' ? 'Paid' : 'COD',
    totalAmount: toCurrencyNumber(order.total || payment?.amount),
    tipAmount: toCurrencyNumber(order.tip_amount),
    contactless: Boolean(order.contactless),
    status: riderStatus,
    backendStatus: order.status,
    deliveryStatus,
    riderId: order.rider_id || null,
    items,
    notes: order.order_channel?.replace(/_/g, ' ') || 'registered customer',
    customerMessage: instructionBits.join(' ') || 'No extra delivery instructions.',
    source: 'api',
  };
}

function dedupeOrders(...collections) {
  const seen = new Set();
  const merged = [];

  collections.flat().forEach((order) => {
    const key = order.backendId || order.id;
    if (seen.has(key)) return;
    seen.add(key);
    merged.push(order);
  });

  return merged;
}

export function RiderProvider({ children }) {
  const { token, user } = useAuth();
  const [online, setOnlineState] = useState(true);
  const [orders, setOrders] = useState(FALLBACK_ORDERS);
  const [historyOrders, setHistoryOrders] = useState([]);
  const [notifications, setNotifications] = useState(initialNotifications);
  const [loadingOrders, setLoadingOrders] = useState(false);
  const [ordersError, setOrdersError] = useState('');
  const previousAvailableCountRef = useRef(0);

  const addNotification = useCallback((title, message, type = 'update') => {
    setNotifications((current) => [
      {
        id: `notif-${Date.now()}-${Math.round(Math.random() * 1000)}`,
        title,
        message,
        type,
        time: 'Just now',
        unread: true,
      },
      ...current,
    ]);
  }, []);

  const syncOrders = useCallback(async ({ silent = false } = {}) => {
    if (!token || !user?.role?.slug) {
      setOrders(FALLBACK_ORDERS);
      setHistoryOrders([]);
      setOrdersError('');
      previousAvailableCountRef.current = 0;
      return;
    }

    const allowedRoles = ['delivery_rider', 'admin'];
    if (!allowedRoles.includes(user.role.slug)) {
      setOrders(FALLBACK_ORDERS);
      setHistoryOrders([]);
      setOrdersError('Live rider orders require a delivery rider account.');
      previousAvailableCountRef.current = 0;
      return;
    }

    if (!silent) {
      setLoadingOrders(true);
    }
    setOrdersError('');

    try {
      const [availableResponse, mineResponse, historyResponse] = await Promise.all([
        api.get('/rider/orders/available'),
        api.get('/rider/orders/mine'),
        api.get('/rider/orders/history'),
      ]);

      const available = (availableResponse.data?.orders || []).map(mapQueueOrder);
      const mine = (mineResponse.data?.orders || []).map(mapQueueOrder);
      const history = (historyResponse.data?.orders || []).map(mapQueueOrder);

      setOnlineState(Boolean(
        mineResponse.data?.online ??
        availableResponse.data?.online ??
        historyResponse.data?.online ??
        true,
      ));
      setOrders(dedupeOrders(mine, available));
      setHistoryOrders(history);

      if (!silent) {
        addNotification('Orders synced', `${mine.length} active and ${available.length} available deliveries loaded.`, 'new');
      }

      if (silent && available.length > previousAvailableCountRef.current) {
        const newCount = available.length - previousAvailableCountRef.current;
        addNotification(
          'New delivery request',
          `${newCount} new order${newCount === 1 ? '' : 's'} ready for dispatch.`,
          'new',
        );
      }

      previousAvailableCountRef.current = available.length;
    } catch {
      setOrders(FALLBACK_ORDERS);
      setHistoryOrders([]);
      setOrdersError('Could not load live rider orders. Showing rider demo data.');
      previousAvailableCountRef.current = 0;
    } finally {
      if (!silent) {
        setLoadingOrders(false);
      }
    }
  }, [addNotification, token, user]);

  useEffect(() => {
    syncOrders();
  }, [syncOrders]);

  useEffect(() => {
    if (!token || !user?.role?.slug || !['delivery_rider', 'admin'].includes(user.role.slug)) {
      return undefined;
    }

    const intervalId = setInterval(() => {
      syncOrders({ silent: true });
    }, 8000);

    return () => clearInterval(intervalId);
  }, [syncOrders, token, user]);

  const setOnline = useCallback(async (nextOnline) => {
    setOnlineState(nextOnline);

    if (!token || !user?.role?.slug || !['delivery_rider', 'admin'].includes(user.role.slug)) {
      return;
    }

    try {
      await api.patch('/rider/availability', { online: nextOnline });
      addNotification(
        nextOnline ? 'You are online' : 'You are offline',
        nextOnline ? 'New delivery requests can reach you now.' : 'You will be hidden from available delivery requests.',
        'update',
      );
      await syncOrders();
    } catch {
      setOnlineState((current) => !current);
      addNotification('Availability update failed', 'Could not change rider availability right now.', 'warning');
    }
  }, [addNotification, syncOrders, token, user]);

  const selectedOrder = useMemo(() => {
    const assigned = orders.find((order) => ['Accepted', 'Picked Up'].includes(order.status));
    return assigned || orders.find((order) => order.status !== 'Delivered') || orders[0] || null;
  }, [orders]);

  const updateLocalOrder = useCallback((orderId, nextStatus) => {
    setOrders((current) =>
      current.map((order) => (order.id === orderId ? { ...order, status: nextStatus } : order)),
    );
  }, []);

  const handleOrderAction = useCallback(async (orderId, action, extra = {}) => {
    const target = orders.find((order) => order.id === orderId);
    if (!target) return;

    if (action === 'decline') {
      if (target.source === 'api' && target.backendId) {
        try {
          await api.patch(`/orders/${target.backendId}/delivery`, { action: 'decline' });
          await syncOrders();
        } catch {
          addNotification('Decline failed', `Order ${orderId} could not be released right now.`, 'warning');
          return;
        }
      }

      addNotification('Order skipped', `Order ${orderId} stayed in queue for another rider.`, 'warning');
      return;
    }

    if (action === 'accept') {
      if (target.source === 'api' && target.backendId) {
        try {
          await api.patch(`/orders/${target.backendId}/delivery`, { action: 'accept' });
          await syncOrders();
        } catch {
          addNotification('Accept failed', `Order ${orderId} could not be accepted.`, 'warning');
          return;
        }
      } else {
        updateLocalOrder(orderId, 'Accepted');
      }

      addNotification('Order accepted', `You accepted order ${orderId}.`, 'new');
      return;
    }

    if (action === 'picked_up') {
      if (target.source === 'api' && target.backendId) {
        try {
          await api.patch(`/orders/${target.backendId}/delivery`, { action: 'picked_up' });
          await syncOrders();
        } catch {
          addNotification('Pickup failed', `Order ${orderId} could not be marked as picked up.`, 'warning');
          return;
        }
      } else {
        updateLocalOrder(orderId, 'Picked Up');
      }

      addNotification('Order picked up', `Order ${orderId} is marked as picked up.`, 'success');
      return;
    }

    if (action === 'delivered') {
      if (target.source === 'api' && target.backendId) {
        try {
          await api.patch(`/orders/${target.backendId}/delivery`, { action: 'delivered', ...extra });
          await syncOrders();
        } catch {
          addNotification('Delivery save failed', `Order ${orderId} could not be marked delivered.`, 'warning');
          return;
        }
      } else {
        updateLocalOrder(orderId, 'Delivered');
      }

      addNotification('Order delivered', `Order ${orderId} is complete.`, 'success');
    }
  }, [addNotification, orders, syncOrders, updateLocalOrder]);

  const markNotificationsRead = useCallback(() => {
    setNotifications((current) => current.map((item) => ({ ...item, unread: false })));
  }, []);

  const todayDelivered = historyOrders.filter((order) => order.status === 'Delivered');
  const activeOrders = orders.filter((order) => order.status !== 'Delivered');
  const totalEarnings = todayDelivered.reduce((sum, order) => sum + order.totalAmount * 0.18, 0);
  const totalTips = todayDelivered.reduce((sum, order) => sum + (order.tipAmount || 0), 0);

  const value = useMemo(
    () => ({
      online,
      setOnline,
      orders,
      historyOrders,
      selectedOrder,
      notifications,
      activeOrders,
      todayDelivered,
      totalEarnings,
      totalTips,
      loadingOrders,
      ordersError,
      handleOrderAction,
      markNotificationsRead,
      refreshOrders: syncOrders,
    }),
    [
      activeOrders,
      handleOrderAction,
      historyOrders,
      loadingOrders,
      markNotificationsRead,
      notifications,
      online,
      orders,
      ordersError,
      selectedOrder,
      setOnline,
      syncOrders,
      todayDelivered,
      totalEarnings,
      totalTips,
    ],
  );

  return <RiderContext.Provider value={value}>{children}</RiderContext.Provider>;
}

export function useRider() {
  const context = useContext(RiderContext);
  if (!context) {
    throw new Error('useRider must be used within RiderProvider');
  }
  return context;
}
