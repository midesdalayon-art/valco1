import React, { useMemo, useState } from 'react';
import { Pressable, SafeAreaView, ScrollView, StyleSheet, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';

const METHODS = [
  { id: 'gcash', title: 'GCash', subtitle: 'Pay via QR or app' },
  { id: 'cash', title: 'Cash', subtitle: 'Pay on pickup' },
];

export default function PaymentMethodScreen({ navigation, route }) {
  const [selected, setSelected] = useState(route?.params?.selected || 'gcash');
  const methods = useMemo(() => METHODS, []);

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.header}>
          <Pressable style={styles.closeBtn} onPress={() => navigation.goBack()}>
            <Feather name="x" size={18} color="#e8dcc8" />
          </Pressable>
          <View>
            <Text style={styles.eyebrow}>Checkout</Text>
            <Text style={styles.title}>Select a payment method</Text>
          </View>
        </View>

        <View style={styles.list}>
          {methods.map((method) => (
            <Pressable
              key={method.id}
              style={[styles.row, method.id === selected && styles.rowActive]}
              onPress={() => setSelected(method.id)}
            >
              <View style={[styles.iconBox, method.id === selected && styles.iconBoxActive]}>
                <Feather name={method.id === 'gcash' ? 'smartphone' : 'credit-card'} size={18} color="#e8dcc8" />
              </View>
              <View style={{ flex: 1 }}>
                <Text style={styles.rowTitle}>{method.title}</Text>
                {method.subtitle ? <Text style={styles.rowSub}>{method.subtitle}</Text> : null}
              </View>
              <View style={[styles.radio, method.id === selected && styles.radioActive]} />
            </Pressable>
          ))}
        </View>

        <Pressable
          style={styles.okBtn}
          onPress={() => navigation.navigate('Checkout', { paymentMethod: selected })}
        >
          <Text style={styles.okText}>OK</Text>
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
    width: '100%',
    maxWidth: 520,
    alignSelf: 'center',
    paddingHorizontal: 20,
    paddingTop: 16,
    paddingBottom: 28,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginBottom: 16,
  },
  closeBtn: {
    width: 34,
    height: 34,
    borderRadius: 999,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#151210',
  },
  eyebrow: {
    color: '#6b5d4a',
    textTransform: 'uppercase',
    letterSpacing: 2,
    fontSize: 11,
  },
  title: {
    color: '#e8dcc8',
    fontSize: 18,
    fontWeight: '700',
  },
  list: {
    gap: 12,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    padding: 12,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    shadowColor: '#000',
    shadowOpacity: 0.2,
    shadowRadius: 8,
    shadowOffset: { width: 0, height: 3 },
    elevation: 3,
  },
  rowActive: {
    borderColor: 'rgba(201, 146, 42, 0.6)',
    backgroundColor: 'rgba(201, 146, 42, 0.12)',
  },
  iconBox: {
    width: 38,
    height: 38,
    borderRadius: 10,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  iconBoxActive: {
    backgroundColor: 'rgba(201, 146, 42, 0.28)',
  },
  rowTitle: {
    color: '#e8dcc8',
    fontWeight: '600',
  },
  rowSub: {
    color: '#6b5d4a',
    fontSize: 12,
    marginTop: 2,
  },
  radio: {
    width: 18,
    height: 18,
    borderRadius: 9,
    borderWidth: 2,
    borderColor: '#6b5d4a',
  },
  radioActive: {
    borderColor: '#c9922a',
    backgroundColor: '#c9922a',
  },
  okBtn: {
    marginTop: 24,
    backgroundColor: '#c9922a',
    paddingVertical: 12,
    borderRadius: 14,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
    elevation: 6,
  },
  okText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});
