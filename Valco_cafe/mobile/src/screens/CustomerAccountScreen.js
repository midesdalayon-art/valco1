import React from 'react';
import { Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useAuth } from '../context/AuthContext';
import { useFavorites } from '../context/FavoritesContext';

function ActionCard({ icon, title, subtitle, onPress, tone = 'default' }) {
  return (
    <Pressable
      style={[
        styles.actionCard,
        tone === 'danger' ? styles.actionCardDanger : null,
      ]}
      onPress={onPress}
    >
      <View style={[styles.actionIcon, tone === 'danger' ? styles.actionIconDanger : null]}>
        <Feather name={icon} size={18} color={tone === 'danger' ? '#f7c8c8' : '#d8a548'} />
      </View>
      <View style={{ flex: 1 }}>
        <Text style={[styles.actionTitle, tone === 'danger' ? styles.actionTitleDanger : null]}>{title}</Text>
        <Text style={styles.actionSubtitle}>{subtitle}</Text>
      </View>
      <Feather name="chevron-right" size={18} color="#6b5d4a" />
    </Pressable>
  );
}

export default function CustomerAccountScreen({ navigation }) {
  const { user, logout } = useAuth();
  const { count } = useFavorites();

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.heroCard}>
          <Text style={styles.eyebrow}>Customer Account</Text>
          <Text style={styles.title}>{user?.name || 'ValcoCafe Customer'}</Text>
          <Text style={styles.subtitle}>{user?.email || 'customer@valcocafe.app'}</Text>
        </View>

        <View style={styles.detailsCard}>
          <Text style={styles.sectionTitle}>Saved details</Text>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Phone</Text>
            <Text style={styles.detailValue}>{user?.phone || 'Not set'}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Location type</Text>
            <Text style={styles.detailValue}>{user?.location_type || 'Not set'}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>Address</Text>
            <Text style={styles.detailValue}>{user?.address_line || 'Not set'}</Text>
          </View>
          <View style={styles.detailRow}>
            <Text style={styles.detailLabel}>City</Text>
            <Text style={styles.detailValue}>{user?.address_city || 'Valencia City'}</Text>
          </View>
        </View>

        <View style={styles.shortcutsRow}>
          <Pressable style={styles.shortcutCard} onPress={() => navigation.navigate('CustomerHistory')}>
            <View style={styles.shortcutIconWrap}>
              <Feather name="file-text" size={18} color="#d8a548" />
            </View>
            <Text style={styles.shortcutTitle}>Orders</Text>
          </Pressable>

          <Pressable style={styles.shortcutCard} onPress={() => navigation.navigate('CustomerFavorites')}>
            <View style={styles.shortcutIconWrap}>
              <Feather name="heart" size={18} color="#d8a548" />
            </View>
            <Text style={styles.shortcutTitle}>Favourites</Text>
            <Text style={styles.shortcutMeta}>{count} saved</Text>
          </Pressable>

          <Pressable style={styles.shortcutCard} onPress={() => navigation.navigate('ProfileSetup')}>
            <View style={styles.shortcutIconWrap}>
              <Feather name="map-pin" size={18} color="#d8a548" />
            </View>
            <Text style={styles.shortcutTitle}>Addresses</Text>
          </Pressable>
        </View>

        <View style={styles.actionsWrap}>
          <ActionCard
            icon="edit-3"
            title="Edit Profile"
            subtitle="Update your delivery details and contact information."
            onPress={() => navigation.navigate('ProfileSetup')}
          />
          <ActionCard
            icon="log-out"
            title="Logout"
            subtitle="Sign out of your customer account."
            onPress={logout}
            tone="danger"
          />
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
    marginTop: 8,
  },
  detailsCard: {
    backgroundColor: '#13110e',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 18,
  },
  sectionTitle: {
    color: '#f5ebdc',
    fontSize: 18,
    fontWeight: '700',
    marginBottom: 12,
  },
  detailRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
    borderTopWidth: 1,
    borderTopColor: '#221d18',
    paddingTop: 12,
  },
  detailLabel: {
    color: '#8d7c68',
    flex: 1,
  },
  detailValue: {
    color: '#f5ebdc',
    flex: 1,
    textAlign: 'right',
    fontWeight: '600',
  },
  actionsWrap: {
    gap: 12,
  },
  shortcutsRow: {
    flexDirection: 'row',
    gap: 10,
  },
  shortcutCard: {
    flex: 1,
    backgroundColor: '#f7f2ea',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#ddd0bf',
    paddingVertical: 16,
    paddingHorizontal: 10,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 10,
  },
  shortcutIconWrap: {
    width: 40,
    height: 40,
    borderRadius: 14,
    backgroundColor: '#fffaf2',
    borderWidth: 1,
    borderColor: '#eadcc9',
    alignItems: 'center',
    justifyContent: 'center',
  },
  shortcutTitle: {
    color: '#4a3928',
    fontWeight: '700',
    fontSize: 13,
    textAlign: 'center',
  },
  shortcutMeta: {
    color: '#7e6d59',
    fontSize: 11,
    fontWeight: '600',
  },
  actionCard: {
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 16,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  actionCardDanger: {
    borderColor: '#6b3636',
    backgroundColor: '#221111',
  },
  actionIcon: {
    width: 42,
    height: 42,
    borderRadius: 14,
    backgroundColor: 'rgba(216, 165, 72, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  actionIconDanger: {
    backgroundColor: 'rgba(107, 54, 54, 0.35)',
  },
  actionTitle: {
    color: '#f5ebdc',
    fontWeight: '700',
    marginBottom: 4,
  },
  actionTitleDanger: {
    color: '#f7c8c8',
  },
  actionSubtitle: {
    color: '#8d7c68',
    lineHeight: 18,
  },
});
