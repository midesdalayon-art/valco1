import React, { useState } from 'react';
import { ActivityIndicator, Image, Pressable, SafeAreaView, StyleSheet, Text, TextInput, View } from 'react-native';
import { useAuth } from '../context/AuthContext';
import { useAppVariant } from '../appVariant';

export default function RegisterScreen({ navigation }) {
  const { register } = useAuth();
  const { registerTitle, registerSubtitle, registerRoleSlug, registerButtonText } = useAppVariant();
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [passwordConfirmation, setPasswordConfirmation] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleRegister = async () => {
    if (!name || !email || !password || !passwordConfirmation) {
      setError('Please fill in the required fields.');
      return;
    }
    if (password !== passwordConfirmation) {
      setError('Passwords do not match.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      await register({ name, email, phone, password, passwordConfirmation, roleSlug: registerRoleSlug });
    } catch (err) {
      const apiMessage = err?.response?.data?.message;
      const validation = err?.response?.data?.errors;
      const firstValidation = validation ? Object.values(validation)[0]?.[0] : '';
      const networkMessage = err?.message === 'Network Error' ? 'Cannot reach the server. Check API URL.' : '';
      setError(apiMessage || firstValidation || networkMessage || 'Registration failed. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <SafeAreaView style={styles.screen}>
      <View style={styles.card}>
        <Image source={require('../assets/valcologo.png')} style={styles.logo} />
        <Text style={styles.brand}>ValcoCafe</Text>
        <Text style={styles.title}>{registerTitle}</Text>
        <Text style={styles.subtitle}>{registerSubtitle}</Text>

        {error ? <Text style={styles.error}>{error}</Text> : null}

        <Text style={styles.label}>Full Name</Text>
        <TextInput
          style={styles.input}
          placeholder="Your name"
          placeholderTextColor="#6b5d4a"
          value={name}
          onChangeText={setName}
        />

        <Text style={styles.label}>Email</Text>
        <TextInput
          style={styles.input}
          autoCapitalize="none"
          keyboardType="email-address"
          placeholder="you@example.com"
          placeholderTextColor="#6b5d4a"
          value={email}
          onChangeText={setEmail}
        />

        <Text style={styles.label}>Phone (optional)</Text>
        <TextInput
          style={styles.input}
          keyboardType="phone-pad"
          placeholder="09xxxxxxxxx"
          placeholderTextColor="#6b5d4a"
          value={phone}
          onChangeText={setPhone}
        />

        <Text style={styles.label}>Password</Text>
        <TextInput
          style={styles.input}
          secureTextEntry
          placeholder="••••••••"
          placeholderTextColor="#6b5d4a"
          value={password}
          onChangeText={setPassword}
        />

        <Text style={styles.label}>Confirm Password</Text>
        <TextInput
          style={styles.input}
          secureTextEntry
          placeholder="••••••••"
          placeholderTextColor="#6b5d4a"
          value={passwordConfirmation}
          onChangeText={setPasswordConfirmation}
        />

        <Pressable style={styles.primaryBtn} onPress={handleRegister} disabled={loading}>
          {loading ? <ActivityIndicator color="#0e0c0a" /> : <Text style={styles.primaryText}>{registerButtonText}</Text>}
        </Pressable>

        <Pressable style={styles.link} onPress={() => navigation.goBack()}>
          <Text style={styles.linkText}>Back to login</Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#0e0c0a',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 20,
  },
  card: {
    width: '100%',
    maxWidth: 420,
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
    alignSelf: 'center',
    marginBottom: 10,
    borderRadius: 16,
  },
  title: {
    color: '#e8dcc8',
    fontSize: 24,
    fontWeight: '700',
  },
  subtitle: {
    color: '#6b5d4a',
    marginTop: 6,
    marginBottom: 16,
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
  link: {
    marginTop: 14,
    alignItems: 'center',
  },
  linkText: {
    color: '#e8dcc8',
  },
  error: {
    color: '#f4b4a4',
    marginBottom: 8,
  },
});
