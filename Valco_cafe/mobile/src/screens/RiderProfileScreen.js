import React from 'react';
import { Image, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useAuth } from '../context/AuthContext';
import { useRider } from '../context/RiderContext';

function StatCard({ label, value, icon }) {
  return (
    <View style={styles.statCard}>
      <View style={styles.statIcon}>
        <Feather name={icon} size={16} color="#d8a548" />
      </View>
      <Text style={styles.statValue}>{value}</Text>
      <Text style={styles.statLabel}>{label}</Text>
    </View>
  );
}

export default function RiderProfileScreen() {
  const { user, logout } = useAuth();
  const { online, setOnline, activeOrders, todayDelivered } = useRider();

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <View style={styles.heroTop}>
            <View style={styles.avatarWrap}>
              <Image source={require('../assets/valcologo.png')} style={styles.logo} />
            </View>
            <View style={{ flex: 1 }}>
              <Text style={styles.eyebrow}>Rider Profile</Text>
              <Text style={styles.title}>{user?.name || 'ValcoCafe Rider'}</Text>
              <Text style={styles.subtitle}>{user?.email || 'rider@valcocafe.app'}</Text>
            </View>
          </View>

          <View style={styles.statusStrip}>
            <View style={[styles.statusDot, online ? styles.statusDotOnline : styles.statusDotOffline]} />
            <Text style={styles.statusStripText}>
              {online ? 'Online and receiving delivery requests' : 'Offline and hidden from dispatch'}
            </Text>
          </View>
        </View>

        <View style={styles.statsRow}>
          <StatCard label="Active deliveries" value={activeOrders.length} icon="truck" />
          <StatCard label="Completed today" value={todayDelivered.length} icon="check-circle" />
        </View>

        <View style={styles.sectionCard}>
          <View style={styles.sectionHeader}>
            <Text style={styles.sectionTitle}>Availability</Text>
            <Text style={styles.sectionHint}>Dispatch control</Text>
          </View>

          <View style={styles.toggleRow}>
            <Pressable style={[styles.toggleBtn, online && styles.toggleBtnActive]} onPress={() => setOnline(true)}>
              <Feather name="radio" size={15} color={online ? '#0f110d' : '#f5ebdc'} />
              <Text style={[styles.toggleLabel, online && styles.toggleLabelActive]}>Go Online</Text>
            </Pressable>
            <Pressable style={[styles.toggleBtn, !online && styles.toggleBtnOffline]} onPress={() => setOnline(false)}>
              <Feather name="pause-circle" size={15} color="#f5ebdc" />
              <Text style={styles.toggleLabel}>Go Offline</Text>
            </Pressable>
          </View>
        </View>

        <View style={styles.sectionCard}>
          <View style={styles.sectionHeader}>
            <Text style={styles.sectionTitle}>Account</Text>
            <Text style={styles.sectionHint}>Quick details</Text>
          </View>

          <View style={styles.infoRow}>
            <Text style={styles.infoLabel}>Display name</Text>
            <Text style={styles.infoValue}>{user?.name || 'ValcoCafe Rider'}</Text>
          </View>
          <View style={styles.infoRow}>
            <Text style={styles.infoLabel}>Email</Text>
            <Text style={styles.infoValue}>{user?.email || 'rider@valcocafe.app'}</Text>
          </View>
          <View style={styles.infoRow}>
            <Text style={styles.infoLabel}>Role</Text>
            <Text style={styles.infoValue}>Delivery Rider</Text>
          </View>
        </View>

        <Pressable style={styles.logoutBtn} onPress={logout}>
          <Feather name="log-out" size={16} color="#0f110d" />
          <Text style={styles.logoutText}>Logout</Text>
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
  heroTop: {
    flexDirection: 'row',
    gap: 14,
    alignItems: 'center',
  },
  avatarWrap: {
    width: 72,
    height: 72,
    borderRadius: 22,
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#201a16',
    alignItems: 'center',
    justifyContent: 'center',
  },
  logo: {
    width: 52,
    height: 52,
    borderRadius: 16,
  },
  eyebrow: {
    color: '#7b6a55',
    letterSpacing: 2.2,
    textTransform: 'uppercase',
    fontSize: 11,
  },
  title: {
    color: '#f5ebdc',
    fontSize: 26,
    fontWeight: '700',
    marginTop: 6,
  },
  subtitle: {
    color: '#8d7c68',
    marginTop: 6,
  },
  statusStrip: {
    marginTop: 16,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#201a16',
    backgroundColor: '#0f0d0b',
    padding: 14,
    flexDirection: 'row',
    gap: 10,
    alignItems: 'center',
  },
  statusDot: {
    width: 10,
    height: 10,
    borderRadius: 5,
  },
  statusDotOnline: {
    backgroundColor: '#84e38b',
  },
  statusDotOffline: {
    backgroundColor: '#ff8c8c',
  },
  statusStripText: {
    flex: 1,
    color: '#d8cdbd',
    lineHeight: 20,
  },
  statsRow: {
    flexDirection: 'row',
    gap: 10,
  },
  statCard: {
    flex: 1,
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
  },
  statIcon: {
    width: 36,
    height: 36,
    borderRadius: 12,
    backgroundColor: 'rgba(216, 165, 72, 0.12)',
    borderWidth: 1,
    borderColor: 'rgba(216, 165, 72, 0.2)',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 12,
  },
  statValue: {
    color: '#f5ebdc',
    fontSize: 24,
    fontWeight: '700',
  },
  statLabel: {
    color: '#8d7c68',
    marginTop: 6,
    fontSize: 12,
  },
  sectionCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
    gap: 14,
  },
  sectionHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    gap: 12,
  },
  sectionTitle: {
    color: '#f5ebdc',
    fontSize: 18,
    fontWeight: '700',
  },
  sectionHint: {
    color: '#8d7c68',
    fontSize: 12,
  },
  toggleRow: {
    flexDirection: 'row',
    gap: 10,
  },
  toggleBtn: {
    flex: 1,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#0f0d0b',
    paddingVertical: 14,
    alignItems: 'center',
    justifyContent: 'center',
    flexDirection: 'row',
    gap: 8,
  },
  toggleBtnActive: {
    backgroundColor: '#9edd76',
    borderColor: '#9edd76',
  },
  toggleBtnOffline: {
    backgroundColor: '#432323',
    borderColor: '#6b3636',
  },
  toggleLabel: {
    color: '#f5ebdc',
    fontWeight: '700',
  },
  toggleLabelActive: {
    color: '#0f110d',
  },
  infoRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
    borderTopWidth: 1,
    borderTopColor: '#221d18',
    paddingTop: 12,
  },
  infoLabel: {
    color: '#8d7c68',
    flex: 1,
  },
  infoValue: {
    color: '#f5ebdc',
    flex: 1,
    textAlign: 'right',
    fontWeight: '600',
  },
  logoutBtn: {
    backgroundColor: '#d8a548',
    borderRadius: 16,
    paddingVertical: 14,
    alignItems: 'center',
    justifyContent: 'center',
    flexDirection: 'row',
    gap: 8,
  },
  logoutText: {
    color: '#0f110d',
    fontWeight: '700',
  },
});
