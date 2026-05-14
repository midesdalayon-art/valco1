import React, { useEffect } from 'react';
import { Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useRider } from '../context/RiderContext';

const ICON_BY_TYPE = {
  new: 'bell',
  success: 'check-circle',
  message: 'message-circle',
  warning: 'alert-circle',
  update: 'refresh-cw',
};

export default function RiderNotificationsScreen({ navigation }) {
  const { notifications, markNotificationsRead } = useRider();
  const unreadCount = notifications.filter((item) => item.unread).length;

  useEffect(() => {
    markNotificationsRead();
  }, [markNotificationsRead]);

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Notifications Panel</Text>
          <Text style={styles.title}>Alerts, updates, and dispatch activity</Text>
          <Text style={styles.subtitle}>Keep an eye on new delivery requests, status saves, and rider availability updates.</Text>
        </View>

        <View style={styles.summaryCard}>
          <View>
            <Text style={styles.summaryValue}>{notifications.length}</Text>
            <Text style={styles.summaryLabel}>Total activity cards</Text>
          </View>
          <View style={styles.summaryBadge}>
            <Text style={styles.summaryBadgeText}>{unreadCount} unread</Text>
          </View>
        </View>

        {notifications.length === 0 ? (
          <View style={styles.emptyState}>
            <Feather name="bell-off" size={18} color="#8d7c68" />
            <Text style={styles.emptyTitle}>No notifications yet</Text>
            <Text style={styles.emptyText}>New delivery requests and order updates will appear here.</Text>
          </View>
        ) : (
          notifications.map((item) => (
            <Pressable
              key={item.id}
              style={({ pressed }) => [
                styles.card,
                item.unread ? styles.cardUnread : null,
                pressed ? styles.cardPressed : null,
              ]}
              onPress={() => navigation.navigate('Dashboard')}
            >
              <View style={styles.iconWrap}>
                <Feather name={ICON_BY_TYPE[item.type] || 'bell'} size={18} color="#d8a548" />
              </View>
              <View style={styles.content}>
                <View style={styles.row}>
                  <Text style={styles.cardTitle}>{item.title}</Text>
                  <Text style={styles.time}>{item.time}</Text>
                </View>
                <Text style={styles.message}>{item.message}</Text>
                <View style={styles.metaRow}>
                  <Text style={styles.typeBadge}>{item.type || 'update'}</Text>
                  {item.unread ? <Text style={styles.badge}>New alert</Text> : <Text style={styles.readBadge}>Seen</Text>}
                </View>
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
    gap: 12,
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
  summaryCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  summaryValue: {
    color: '#f5ebdc',
    fontSize: 24,
    fontWeight: '700',
  },
  summaryLabel: {
    color: '#8d7c68',
    marginTop: 4,
  },
  summaryBadge: {
    borderRadius: 999,
    backgroundColor: 'rgba(216, 165, 72, 0.14)',
    borderWidth: 1,
    borderColor: 'rgba(216, 165, 72, 0.28)',
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  summaryBadgeText: {
    color: '#d8a548',
    fontWeight: '700',
    fontSize: 12,
  },
  emptyState: {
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
  card: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    flexDirection: 'row',
    gap: 12,
  },
  cardUnread: {
    borderColor: 'rgba(216, 165, 72, 0.55)',
  },
  cardPressed: {
    opacity: 0.88,
    transform: [{ scale: 0.99 }],
  },
  iconWrap: {
    width: 44,
    height: 44,
    borderRadius: 16,
    backgroundColor: '#0f0d0b',
    alignItems: 'center',
    justifyContent: 'center',
  },
  content: {
    flex: 1,
  },
  row: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 10,
  },
  cardTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
    flex: 1,
  },
  time: {
    color: '#8d7c68',
    fontSize: 12,
  },
  message: {
    color: '#d8cdbd',
    marginTop: 8,
    lineHeight: 20,
  },
  metaRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginTop: 12,
    gap: 10,
  },
  typeBadge: {
    color: '#8d7c68',
    textTransform: 'capitalize',
    fontSize: 12,
  },
  badge: {
    color: '#d8a548',
    fontWeight: '700',
    fontSize: 12,
  },
  readBadge: {
    color: '#6b5d4a',
    fontWeight: '700',
    fontSize: 12,
  },
});
