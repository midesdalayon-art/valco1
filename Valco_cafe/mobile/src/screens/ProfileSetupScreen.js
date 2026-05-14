import React, { useState } from 'react';
import { ActivityIndicator, Image, Pressable, SafeAreaView, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useAuth } from '../context/AuthContext';

export default function ProfileSetupScreen({ navigation }) {
  const { user, updateProfile } = useAuth();
  const [name, setName] = useState(user?.name || '');
  const [phone, setPhone] = useState(user?.phone || '');
  const [locationType, setLocationType] = useState(user?.location_type || 'home');
  const [addressLine, setAddressLine] = useState(user?.address_line || '');
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const city = 'Valencia City';
  const username = user?.email ? user.email.split('@')[0] : 'Not set';
  const defaultDeliveryLabel = locationType === 'work' ? 'Work' : 'Home';
  const accountStatus = user?.is_active === false ? 'Suspended' : 'Active';
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const isEditing = Boolean(user?.location_type && user?.address_line && user?.address_city);

  const handleSave = async () => {
    if (!name || !phone || !addressLine) {
      setError('Please complete all required fields.');
      return;
    }
    if (newPassword && !currentPassword) {
      setError('Enter your current password before setting a new one.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      await updateProfile({
        name,
        phone,
        locationType,
        addressLine,
        currentPassword,
        newPassword,
      });
      setCurrentPassword('');
      setNewPassword('');
      if (navigation?.canGoBack()) {
        navigation.goBack();
      }
    } catch (err) {
      const apiMessage = err?.response?.data?.message;
      const validation = err?.response?.data?.errors;
      const firstValidation = validation ? Object.values(validation)[0]?.[0] : '';
      const serverError = err?.response?.status >= 500;
      const migrationHint =
        typeof apiMessage === 'string' &&
        (apiMessage.includes('address_city') || apiMessage.includes('address_line'));
      if (firstValidation) {
        setError(firstValidation);
      } else if (migrationHint) {
        setError('Server needs a database update. Please run the backend migration.');
      } else if (serverError) {
        setError('Server error. Please try again in a moment.');
      } else {
        setError(apiMessage || 'Profile update failed.');
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <Pressable style={styles.backButton} onPress={() => navigation.goBack()}>
          <Feather name="arrow-left" size={16} color="#f5ebdc" />
          <Text style={styles.backText}>Back</Text>
        </Pressable>

        <View style={styles.card}>
          <View style={styles.heroRow}>
            <Image source={require('../assets/valcologo.png')} style={styles.logo} />
            <View style={{ flex: 1 }}>
              <Text style={styles.brand}>ValcoCafe</Text>
              <Text style={styles.title}>{isEditing ? 'Edit your profile' : 'Complete your profile'}</Text>
              <Text style={styles.subtitle}>
                {isEditing ? 'Manage your personal, delivery, and account information in one place.' : 'We need a few details before you can order.'}
              </Text>
            </View>
          </View>

          {error ? <Text style={styles.error}>{error}</Text> : null}

          <View style={styles.sectionCard}>
            <Text style={styles.sectionTitle}>1. Personal Information</Text>

            <Text style={styles.label}>Full Name</Text>
            <TextInput
              style={styles.input}
              placeholder="Your full name"
              placeholderTextColor="#6b5d4a"
              value={name}
              onChangeText={setName}
            />

            <Text style={styles.label}>Username</Text>
            <View style={styles.lockedField}>
              <Text style={styles.lockedText}>{username}</Text>
            </View>

            <Text style={styles.label}>Email Address</Text>
            <View style={styles.lockedField}>
              <Text style={styles.lockedText}>{user?.email || 'Not set'}</Text>
            </View>

            <Text style={styles.label}>Contact Number</Text>
            <TextInput
              style={styles.input}
              placeholder="09xxxxxxxxx"
              placeholderTextColor="#6b5d4a"
              keyboardType="phone-pad"
              value={phone}
              onChangeText={setPhone}
            />
          </View>

          <View style={styles.sectionCard}>
            <Text style={styles.sectionTitle}>2. Delivery Information</Text>

            <Text style={styles.label}>Home Address / Saved Address</Text>
            <TextInput
              style={[styles.input, styles.inputMultiline]}
              placeholder="Street, barangay, city"
              placeholderTextColor="#6b5d4a"
              value={addressLine}
              onChangeText={setAddressLine}
              multiline
            />

            <Text style={styles.label}>Landmark</Text>
            <View style={styles.lockedField}>
              <Text style={styles.lockedMuted}>Optional landmark field can be added next.</Text>
            </View>

            <Text style={styles.label}>Default Delivery Location</Text>
            <View style={styles.toggleRow}>
              <Pressable
                style={[styles.toggleBtn, locationType === 'home' && styles.toggleActive]}
                onPress={() => setLocationType('home')}
              >
                <Text style={[styles.toggleText, locationType === 'home' && styles.toggleTextActive]}>Home</Text>
              </Pressable>
              <Pressable
                style={[styles.toggleBtn, locationType === 'work' && styles.toggleActive]}
                onPress={() => setLocationType('work')}
              >
                <Text style={[styles.toggleText, locationType === 'work' && styles.toggleTextActive]}>Work</Text>
              </Pressable>
            </View>

            <View style={styles.infoRow}>
              <View style={styles.infoPill}>
                <Feather name="map-pin" size={14} color="#d8a548" />
                <Text style={styles.infoPillText}>{defaultDeliveryLabel}</Text>
              </View>
              <View style={styles.infoPill}>
                <Feather name="navigation" size={14} color="#d8a548" />
                <Text style={styles.infoPillText}>GPS pending</Text>
              </View>
            </View>

            <Text style={styles.label}>City</Text>
            <View style={styles.lockedField}>
              <Text style={styles.lockedText}>{city}</Text>
            </View>
          </View>

          <View style={styles.sectionCard}>
            <Text style={styles.sectionTitle}>3. Account Credentials</Text>

            <Text style={styles.label}>Username / Email</Text>
            <View style={styles.lockedField}>
              <Text style={styles.lockedText}>{user?.email || username}</Text>
            </View>

            <Text style={styles.label}>Password</Text>
            <TextInput
              style={styles.input}
              placeholder="Current password"
              placeholderTextColor="#6b5d4a"
              value={currentPassword}
              onChangeText={setCurrentPassword}
              secureTextEntry
              autoCapitalize="none"
            />

            <Text style={styles.label}>New Password</Text>
            <TextInput
              style={styles.input}
              placeholder="New password"
              placeholderTextColor="#6b5d4a"
              value={newPassword}
              onChangeText={setNewPassword}
              secureTextEntry
              autoCapitalize="none"
            />

            <Text style={styles.label}>Account Status</Text>
            <View style={styles.statusBadge}>
              <Text style={styles.statusText}>{accountStatus}</Text>
            </View>
          </View>

          <Pressable style={styles.primaryBtn} onPress={handleSave} disabled={loading}>
            {loading ? <ActivityIndicator color="#0e0c0a" /> : <Text style={styles.primaryText}>Save Profile</Text>}
          </Pressable>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#0e0c0a',
  },
  container: {
    padding: 16,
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
  backText: {
    color: '#f5ebdc',
    fontWeight: '700',
    fontSize: 12,
  },
  card: {
    width: '100%',
    backgroundColor: '#13110e',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 24,
    shadowColor: '#000',
    shadowOpacity: 0.4,
    shadowRadius: 14,
    shadowOffset: { width: 0, height: 8 },
    elevation: 8,
  },
  heroRow: {
    flexDirection: 'row',
    gap: 14,
    alignItems: 'center',
    marginBottom: 8,
  },
  brand: {
    color: '#c9922a',
    fontWeight: '700',
    letterSpacing: 1.8,
    textTransform: 'uppercase',
    marginBottom: 6,
  },
  logo: {
    width: 72,
    height: 72,
    borderRadius: 16,
  },
  title: {
    color: '#e8dcc8',
    fontSize: 22,
    fontWeight: '700',
  },
  subtitle: {
    color: '#6b5d4a',
    marginTop: 6,
    lineHeight: 20,
  },
  sectionCard: {
    marginTop: 16,
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#16120f',
    padding: 16,
  },
  sectionTitle: {
    color: '#f1e4d0',
    fontSize: 17,
    fontWeight: '700',
    marginBottom: 6,
  },
  label: {
    color: '#6b5d4a',
    textTransform: 'uppercase',
    letterSpacing: 1.8,
    fontSize: 11,
    marginTop: 12,
    marginBottom: 6,
  },
  input: {
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#2a2420',
    borderRadius: 12,
    padding: 12,
    color: '#e8dcc8',
  },
  inputMultiline: {
    minHeight: 80,
    textAlignVertical: 'top',
  },
  lockedField: {
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#2a2420',
    borderRadius: 12,
    padding: 12,
  },
  lockedText: {
    color: '#e8dcc8',
    opacity: 0.75,
  },
  lockedMuted: {
    color: '#8f7a63',
    opacity: 0.9,
  },
  toggleRow: {
    flexDirection: 'row',
    gap: 10,
  },
  toggleBtn: {
    flex: 1,
    paddingVertical: 10,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: '#2a2420',
    alignItems: 'center',
  },
  toggleActive: {
    backgroundColor: '#c9922a',
    borderColor: '#c9922a',
  },
  toggleText: {
    color: '#e8dcc8',
    fontWeight: '600',
  },
  toggleTextActive: {
    color: '#0e0c0a',
  },
  infoRow: {
    flexDirection: 'row',
    gap: 10,
    flexWrap: 'wrap',
    marginTop: 12,
  },
  infoPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    borderRadius: 999,
    borderWidth: 1,
    borderColor: '#3a3026',
    backgroundColor: '#1d1814',
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  infoPillText: {
    color: '#e8dcc8',
    fontWeight: '600',
    fontSize: 12,
  },
  statusBadge: {
    alignSelf: 'flex-start',
    borderRadius: 999,
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    backgroundColor: 'rgba(201, 146, 42, 0.12)',
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  statusText: {
    color: '#d8a548',
    fontWeight: '700',
    fontSize: 12,
  },
  primaryBtn: {
    marginTop: 18,
    backgroundColor: '#c9922a',
    paddingVertical: 12,
    borderRadius: 14,
    alignItems: 'center',
  },
  primaryText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
  error: {
    color: '#f4b4a4',
    marginBottom: 8,
  },
});
