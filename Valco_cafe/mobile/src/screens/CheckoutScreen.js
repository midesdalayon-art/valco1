import React, { useEffect, useMemo, useState } from 'react';
import { Alert, Image, Linking, Pressable, SafeAreaView, ScrollView, StyleSheet, Switch, Text, TextInput, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { api } from '../api/client';
import { useCart } from '../context/CartContext';
import { useAuth } from '../context/AuthContext';
import GoogleMapEmbed from '../components/GoogleMapEmbed';
import ValenciaAddressInput from '../components/ValenciaAddressInput';
import { VALENCIA_ADDRESS_ERROR, isAllowedValenciaAddress } from '../data/valenciaAddresses';

const formatCurrency = (value) =>
  `PHP ${Number(value || 0).toLocaleString('en-PH', { minimumFractionDigits: 2 })}`;

const TIP_OPTIONS = [0, 20, 50, 100];

export default function CheckoutScreen({ navigation, route }) {
  const { items, total, clear } = useCart();
  const { user } = useAuth();
  const [contactless, setContactless] = useState(true);
  const [instruction, setInstruction] = useState('');
  const [tip, setTip] = useState(0);
  const [placing, setPlacing] = useState(false);
  const [paymentMethod, setPaymentMethod] = useState('gcash');
  const [paymentReference, setPaymentReference] = useState('');
  const profileAddress = [user?.address_line, user?.address_city || 'Valencia City'].filter(Boolean).join(', ');
  const [deliveryAddress, setDeliveryAddress] = useState(profileAddress);
  const [error, setError] = useState('');

  const subtotal = useMemo(
    () => items.reduce((sum, item) => sum + Number(item.price || 0) * Number(item.quantity || 1), 0),
    [items],
  );
  const deliveryFee = 0;
  const grandTotal = subtotal + deliveryFee + tip;

  const openDeliveryAddressOnMap = async () => {
    if (!deliveryAddress) {
      Alert.alert('Address required', 'Add your delivery address in your profile before opening Google Maps.');
      return;
    }

    const destination = encodeURIComponent(deliveryAddress);

    try {
      await Linking.openURL(`https://www.google.com/maps/search/?api=1&query=${destination}`);
    } catch {
      Alert.alert('Unable to open map', 'Google Maps could not be opened right now.');
    }
  };

  useEffect(() => {
    if (route?.params?.paymentMethod) {
      setPaymentMethod(route.params.paymentMethod);
    }
  }, [route?.params?.paymentMethod]);

  useEffect(() => {
    setDeliveryAddress((currentAddress) => currentAddress || profileAddress);
  }, [profileAddress]);

  const placeOrder = async () => {
    if (!items.length || placing) return;
    const cleanDeliveryAddress = deliveryAddress.trim();
    if (!cleanDeliveryAddress) {
      setError('Delivery address is required.');
      return;
    }
    if (!isAllowedValenciaAddress(cleanDeliveryAddress)) {
      setError(VALENCIA_ADDRESS_ERROR);
      return;
    }
    if (paymentMethod === 'gcash' && !paymentReference.trim()) {
      setError('GCash reference number is required.');
      return;
    }
    setPlacing(true);
    setError('');
    try {
      const isGcash = paymentMethod === 'gcash';
      const payload = {
        order_channel: user ? 'registered_customer' : 'guest_kiosk',
        delivery_address: cleanDeliveryAddress,
        instructions: instruction.trim() || null,
        contactless,
        tip_amount: tip,
        items: items.map((item) => ({
          menu_item_id: item.id,
          quantity: item.quantity,
        })),
        payment: {
          method: isGcash ? 'e_wallet' : 'cash',
          amount: grandTotal,
          status: isGcash ? 'pending' : 'paid',
          reference: isGcash ? paymentReference.trim() : null,
        },
      };
      const { data } = await api.post('/orders', payload);
      clear();
      navigation.replace('OrderTracking', { order: data });
    } catch (error) {
      Alert.alert('Order Failed', 'Please try again in a moment.');
    } finally {
      setPlacing(false);
    }
  };

  const openGcash = async () => {
    try {
      const supported = await Linking.canOpenURL('gcash://');
      if (supported) {
        await Linking.openURL('gcash://');
        return;
      }
      Alert.alert('GCash not available', 'GCash app is not installed on this device.');
    } catch {
      Alert.alert('Unable to open', 'Please open the GCash app manually.');
    }
  };

  const gcashQrUri = 'https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=VALCOCAFE_GCASH_QR';

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.topBar}>
          <Pressable style={styles.closeBtn} onPress={() => navigation.goBack()}>
            <Feather name="x" size={18} color="#e8dcc8" />
          </Pressable>
          <View style={styles.headerBrand}>
            <Image source={require('../assets/valcologo.png')} style={styles.logo} />
            <View>
              <Text style={styles.headerTitle}>Checkout</Text>
              <Text style={styles.headerSub}>ValcoCafe · Valencia City</Text>
            </View>
          </View>
        </View>

        <View style={styles.stepper}>
          {[
            { label: 'Menu', screen: 'Menu' },
            { label: 'Cart', screen: 'Cart' },
            { label: 'Checkout', screen: 'Checkout' },
          ].map((step, index) => {
            const active = index === 2;
            const handlePress = () => {
              if (step.screen === 'Checkout') return;
              navigation.navigate('Main', { screen: step.screen });
            };
            return (
              <Pressable key={step.label} style={styles.stepItem} onPress={handlePress}>
                <View style={[styles.stepDot, active && styles.stepDotActive]}>
                  <Text style={[styles.stepDotText, active && styles.stepDotTextActive]}>{index + 1}</Text>
                </View>
                <Text style={[styles.stepLabel, active && styles.stepLabelActive]}>{step.label}</Text>
                {index < 2 && <View style={styles.stepLine} />}
              </Pressable>
            );
          })}
        </View>

        <View style={styles.cardBlock}>
          <View style={styles.cardHeader}>
            <View style={styles.iconBadge}>
              <Feather name="map-pin" size={16} color="#e8dcc8" />
            </View>
            <Text style={styles.cardHeaderTitle}>Delivery address</Text>
            <Pressable style={styles.editChip} onPress={openDeliveryAddressOnMap}>
              <Text style={styles.editText}>Open Map</Text>
            </Pressable>
          </View>

          <Pressable style={styles.mapPreview} onPress={openDeliveryAddressOnMap}>
            <GoogleMapEmbed address={deliveryAddress || 'Valencia City Bukidnon'} height={120} />
            <View style={styles.mapOverlay}>
              <View style={styles.mapOverlayPin} />
              <Text style={styles.mapText}>{deliveryAddress ? 'Live Google Maps preview' : 'Showing Valencia City map preview'}</Text>
            </View>
          </Pressable>

          <ValenciaAddressInput
            value={deliveryAddress}
            onChangeText={setDeliveryAddress}
            label="Choose Delivery Address"
            placeholder="Select or type a Valencia City address"
            error={deliveryAddress.trim() && !isAllowedValenciaAddress(deliveryAddress) ? VALENCIA_ADDRESS_ERROR : ''}
          />

          <View style={styles.addressBlock}>
            <View style={styles.badge}>
              <Text style={styles.badgeText}>{(user?.location_type || 'home').toUpperCase()}</Text>
            </View>
            <Text style={styles.cardTitle}>{user?.name || 'Customer'}</Text>
            <Text style={styles.cardSub}>{user?.address_city || 'Valencia City'}</Text>
            <Text style={styles.cardSub}>{deliveryAddress || 'Complete your profile address.'}</Text>
          </View>

          <Pressable style={styles.rowButton}>
            <Text style={styles.rowButtonText}>+ Add delivery instruction</Text>
          </Pressable>
          <TextInput
            style={styles.input}
            placeholder="e.g. Leave at the door"
            placeholderTextColor="#6b5d4a"
            value={instruction}
            onChangeText={setInstruction}
          />

          <View style={styles.cardRow}>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardTitle}>Contactless delivery</Text>
              <Text style={styles.cardSub}>Your rider will place the order at your door.</Text>
            </View>
            <Switch value={contactless} onValueChange={setContactless} />
          </View>
        </View>

        <View style={styles.cardBlock}>
          <View style={styles.cardHeader}>
            <View style={styles.iconBadge}>
              <Feather name="credit-card" size={16} color="#e8dcc8" />
            </View>
            <Text style={styles.cardHeaderTitle}>Payment method</Text>
            <Pressable style={styles.editChip} onPress={() => navigation.navigate('PaymentMethod', { selected: paymentMethod })}>
              <Text style={styles.editText}>Change</Text>
            </Pressable>
          </View>

          <View style={styles.cardRow}>
            <View style={styles.iconBadge}>
              <Feather name={paymentMethod === 'gcash' ? 'smartphone' : 'credit-card'} size={16} color="#e8dcc8" />
            </View>
            <View style={{ flex: 1 }}>
              <Text style={styles.cardTitle}>{paymentMethod === 'gcash' ? 'GCash' : 'Cash'}</Text>
              <Text style={styles.cardSub}>
                {paymentMethod === 'gcash' ? 'Online payment (needs verification)' : 'Pay on pickup'}
              </Text>
            </View>
            <Text style={styles.cardAmount}>{formatCurrency(grandTotal)}</Text>
          </View>

          {paymentMethod === 'gcash' && (
            <View style={styles.gcashCard}>
              <Text style={styles.cardTitle}>Scan to Pay</Text>
              <Text style={styles.cardSub}>Use the GCash app to scan this QR code.</Text>
              <View style={styles.qrWrap}>
                <Image source={{ uri: gcashQrUri }} style={styles.qrImage} />
              </View>
              <Pressable style={styles.gcashBtn} onPress={openGcash}>
                <Text style={styles.gcashBtnText}>Open GCash App</Text>
              </Pressable>
            </View>
          )}
          {paymentMethod === 'gcash' && (
            <TextInput
              style={styles.input}
              placeholder="GCash reference number"
              placeholderTextColor="#6b5d4a"
              value={paymentReference}
              onChangeText={setPaymentReference}
            />
          )}
          {error ? <Text style={styles.errorText}>{error}</Text> : null}
        </View>

        <View style={styles.cardBlock}>
          <View style={styles.cardHeader}>
            <View style={styles.iconBadge}>
              <Feather name="heart" size={16} color="#e8dcc8" />
            </View>
            <Text style={styles.cardHeaderTitle}>Tip your rider</Text>
            <Text style={styles.cardAmount}>{formatCurrency(tip)}</Text>
          </View>
          <Text style={styles.cardSub}>It will make their day. The full amount goes to your rider.</Text>
          <View style={styles.tipRow}>
            {TIP_OPTIONS.map((value) => (
              <Pressable
                key={value}
                style={[styles.tipChip, value === tip && styles.tipChipActive]}
                onPress={() => setTip(value)}
              >
                <Text style={[styles.tipText, value === tip && styles.tipTextActive]}>
                  {value === 0 ? 'No tip' : `PHP ${value}`}
                </Text>
              </Pressable>
            ))}
          </View>
        </View>

        <View style={styles.cardBlock}>
          <Text style={styles.cardHeaderTitle}>Order summary</Text>
          <View style={styles.summaryList}>
            {items.map((item) => (
              <View key={item.id} style={styles.summaryRow}>
                <Text style={styles.summaryItem} numberOfLines={1}>
                  {item.quantity}x {item.name}
                </Text>
                <Text style={styles.summaryPrice}>{formatCurrency(item.price)}</Text>
              </View>
            ))}
            <View style={styles.divider} />
            <View style={styles.summaryRow}>
              <Text style={styles.summaryLabel}>Subtotal</Text>
              <Text style={styles.summaryPrice}>{formatCurrency(subtotal)}</Text>
            </View>
            <View style={styles.summaryRow}>
              <Text style={styles.summaryLabel}>Delivery fee</Text>
              <Text style={styles.summaryPrice}>{formatCurrency(deliveryFee)}</Text>
            </View>
            {tip > 0 && (
              <View style={styles.summaryRow}>
                <Text style={styles.summaryLabel}>Tip</Text>
                <Text style={styles.summaryPrice}>{formatCurrency(tip)}</Text>
              </View>
            )}
            <View style={styles.summaryRow}>
              <Text style={styles.summaryTotal}>Total</Text>
              <Text style={styles.summaryTotal}>{formatCurrency(grandTotal)}</Text>
            </View>
          </View>
        </View>

        <Pressable style={styles.primaryBtn} onPress={placeOrder} disabled={placing || items.length === 0}>
          <Text style={styles.primaryText}>{placing ? 'Placing...' : 'Place Order'}</Text>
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
    maxWidth: 560,
    alignSelf: 'center',
    paddingHorizontal: 20,
    paddingTop: 16,
    paddingBottom: 32,
  },
  topBar: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginBottom: 12,
  },
  closeBtn: {
    width: 36,
    height: 36,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: '#2a2420',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#13110e',
  },
  headerBrand: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  logo: {
    width: 40,
    height: 40,
    borderRadius: 12,
  },
  headerTitle: {
    color: '#e8dcc8',
    fontSize: 22,
    fontWeight: '700',
  },
  headerSub: {
    color: '#6b5d4a',
    marginTop: 2,
  },
  stepper: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 14,
  },
  stepItem: {
    flex: 1,
    alignItems: 'center',
  },
  stepDot: {
    width: 26,
    height: 26,
    borderRadius: 13,
    borderWidth: 1,
    borderColor: '#2a2420',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#13110e',
  },
  stepDotActive: {
    borderColor: '#c9922a',
    backgroundColor: '#c9922a',
  },
  stepDotText: {
    color: '#e8dcc8',
    fontSize: 11,
    fontWeight: '700',
  },
  stepDotTextActive: {
    color: '#0e0c0a',
  },
  stepLabel: {
    color: '#6b5d4a',
    marginTop: 6,
    fontSize: 11,
  },
  stepLabelActive: {
    color: '#e8dcc8',
    fontWeight: '700',
  },
  stepLine: {
    position: 'absolute',
    right: -18,
    top: 12,
    width: 36,
    height: 2,
    backgroundColor: '#2a2420',
  },
  cardBlock: {
    backgroundColor: '#13110e',
    borderRadius: 18,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 14,
    marginBottom: 16,
    shadowColor: '#000',
    shadowOpacity: 0.2,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
    elevation: 4,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    marginBottom: 10,
  },
  cardHeaderTitle: {
    color: '#e8dcc8',
    fontWeight: '700',
    fontSize: 16,
    flex: 1,
  },
  iconBadge: {
    width: 36,
    height: 36,
    borderRadius: 12,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  editChip: {
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 999,
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    backgroundColor: 'rgba(201, 146, 42, 0.12)',
  },
  editText: {
    color: '#e8dcc8',
    fontSize: 11,
    letterSpacing: 1,
    textTransform: 'uppercase',
  },
  mapPreview: {
    height: 120,
    borderRadius: 14,
    marginBottom: 12,
    overflow: 'hidden',
    position: 'relative',
  },
  mapOverlay: {
    position: 'absolute',
    left: 12,
    right: 12,
    bottom: 12,
    borderRadius: 12,
    backgroundColor: 'rgba(11, 9, 8, 0.78)',
    borderWidth: 1,
    borderColor: 'rgba(42, 36, 32, 0.9)',
    paddingHorizontal: 12,
    paddingVertical: 10,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  mapOverlayPin: {
    width: 12,
    height: 12,
    borderRadius: 6,
    backgroundColor: '#c9922a',
  },
  mapText: {
    color: '#e8dcc8',
    fontSize: 12,
  },
  addressBlock: {
    marginBottom: 8,
  },
  badge: {
    alignSelf: 'flex-start',
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 999,
    backgroundColor: 'rgba(120, 144, 156, 0.2)',
    borderWidth: 1,
    borderColor: 'rgba(120, 144, 156, 0.35)',
    marginBottom: 6,
  },
  badgeText: {
    color: '#e8dcc8',
    fontSize: 10,
    textTransform: 'uppercase',
    letterSpacing: 1,
    fontWeight: '600',
  },
  cardTitle: {
    color: '#e8dcc8',
    fontWeight: '600',
    marginBottom: 2,
  },
  cardSub: {
    color: '#6b5d4a',
    fontSize: 12,
  },
  cardRow: {
    backgroundColor: '#0f0d0b',
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 12,
    marginTop: 10,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 12,
  },
  rowButton: {
    marginTop: 8,
    marginBottom: 8,
  },
  rowButtonText: {
    color: '#c9922a',
    fontWeight: '600',
  },
  input: {
    backgroundColor: '#0f0d0b',
    borderWidth: 1,
    borderColor: '#2a2420',
    borderRadius: 12,
    padding: 12,
    color: '#e8dcc8',
    marginBottom: 10,
  },
  errorText: {
    color: '#f4b4a4',
    marginTop: -2,
    marginBottom: 6,
  },
  cardAmount: {
    color: '#c9922a',
    fontWeight: '700',
  },
  tipRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
    marginTop: 10,
  },
  tipChip: {
    paddingVertical: 8,
    paddingHorizontal: 12,
    borderRadius: 999,
    borderWidth: 1,
    borderColor: '#2a2420',
  },
  tipChipActive: {
    backgroundColor: '#c9922a',
    borderColor: '#c9922a',
  },
  tipText: {
    color: '#e8dcc8',
    fontSize: 12,
  },
  tipTextActive: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
  summaryList: {
    marginTop: 6,
  },
  summaryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  summaryItem: {
    color: '#e8dcc8',
    flex: 1,
    paddingRight: 10,
  },
  summaryLabel: {
    color: '#6b5d4a',
  },
  summaryPrice: {
    color: '#e8dcc8',
  },
  summaryTotal: {
    color: '#c9922a',
    fontWeight: '700',
  },
  divider: {
    height: 1,
    backgroundColor: '#2a2420',
    marginVertical: 8,
  },
  primaryBtn: {
    backgroundColor: '#c9922a',
    borderRadius: 14,
    paddingVertical: 12,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
    elevation: 6,
  },
  primaryText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
  gcashCard: {
    backgroundColor: '#0f0d0b',
    borderRadius: 14,
    borderWidth: 1,
    borderColor: '#2a2420',
    padding: 12,
    marginBottom: 10,
    alignItems: 'center',
  },
  qrWrap: {
    width: 200,
    height: 200,
    borderRadius: 12,
    backgroundColor: '#0b0908',
    borderWidth: 1,
    borderColor: '#2a2420',
    alignItems: 'center',
    justifyContent: 'center',
    marginTop: 10,
    marginBottom: 12,
  },
  qrImage: {
    width: 180,
    height: 180,
    borderRadius: 10,
  },
  gcashBtn: {
    backgroundColor: '#c9922a',
    borderRadius: 12,
    paddingVertical: 10,
    paddingHorizontal: 16,
  },
  gcashBtnText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
});





