import React, { useMemo, useState } from 'react';
import { Image, Pressable, SafeAreaView, ScrollView, StyleSheet, Switch, Text, View } from 'react-native';
import { Feather } from '@expo/vector-icons';
import { useCart } from '../context/CartContext';

const formatCurrency = (value) =>
  `PHP ${Number(value || 0).toLocaleString('en-PH', { minimumFractionDigits: 2 })}`;

export default function CartScreen({ navigation }) {
  const { items, total, setQty, removeItem } = useCart();
  const [cutlery, setCutlery] = useState(false);

  const subtotal = useMemo(() => total, [total]);
  const deliveryFee = 0;
  const processingFee = 0;
  const serviceTax = 0;
  const grandTotal = subtotal + deliveryFee + processingFee + serviceTax;

  if (!items.length) {
    return (
      <SafeAreaView style={styles.screen}>
        <View style={styles.empty}>
          <View style={styles.emptyCard}>
            <View style={styles.emptyIconWrap}>
              <Feather name="shopping-bag" size={28} color="#c9922a" />
            </View>
            <Text style={styles.emptyEyebrow}>ValcoCafe Cart</Text>
            <Text style={styles.emptyTitle}>Your cart is empty</Text>
            <Text style={styles.emptySub}>
              Pick your favorite coffee and food, then come back here to review your order.
            </Text>

            <View style={styles.emptyHints}>
              <View style={styles.emptyHintChip}>
                <Feather name="coffee" size={14} color="#d9b06a" />
                <Text style={styles.emptyHintText}>Coffee picks</Text>
              </View>
              <View style={styles.emptyHintChip}>
                <Feather name="grid" size={14} color="#d9b06a" />
                <Text style={styles.emptyHintText}>Food favorites</Text>
              </View>
            </View>

            <Pressable style={[styles.primaryBtn, styles.emptyPrimaryBtn]} onPress={() => navigation.goBack()}>
              <Text style={styles.primaryBtnText}>Browse Menu</Text>
            </Pressable>
          </View>
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={styles.screen}>
      <ScrollView contentContainerStyle={styles.container} showsVerticalScrollIndicator={false}>
        <View style={styles.header}>
          <Pressable style={styles.closeBtn} onPress={() => navigation.goBack()}>
            <Feather name="x" size={18} color="#e8dcc8" />
          </Pressable>
          <View style={styles.headerBrand}>
            <Image source={require('../assets/valcologo.png')} style={styles.logo} />
            <View>
              <Text style={styles.headerTitle}>Cart</Text>
              <Text style={styles.headerSub}>ValcoCafe · Valencia City</Text>
            </View>
          </View>
        </View>

        <View style={styles.progressBar}>
          <View style={styles.progressFill} />
        </View>

        <View style={styles.etaCard}>
          <View style={styles.etaIcon}>
            <Feather name="clock" size={22} color="#e8dcc8" />
          </View>
          <View style={{ flex: 1 }}>
            <Text style={styles.etaLabel}>Estimated pickup</Text>
            <Text style={styles.etaValue}>ASAP (15-20 min)</Text>
            <Pressable>
              <Text style={styles.etaLink}>Change</Text>
            </Pressable>
          </View>
        </View>

        <View style={styles.section}>
          {items.map((item) => (
            <View key={item.id} style={styles.itemRow}>
              <View style={styles.qtyBox}>
                <Pressable onPress={() => setQty(item.id, item.quantity + 1)}>
                  <Feather name="chevron-up" size={16} color="#c9922a" />
                </Pressable>
                <Text style={styles.qtyText}>{item.quantity}</Text>
                <Pressable onPress={() => setQty(item.id, item.quantity - 1)}>
                  <Feather name="chevron-down" size={16} color="#c9922a" />
                </Pressable>
              </View>
              <View style={styles.itemImageWrap}>
                {item.image_url ? (
                  <Image source={{ uri: item.image_url }} style={styles.itemImage} />
                ) : (
                  <Text style={styles.itemFallback}>{item.name?.charAt(0) || 'V'}</Text>
                )}
              </View>
              <View style={styles.itemInfo}>
                <Text style={styles.itemName}>{item.name}</Text>
                <Text style={styles.itemPrice}>{formatCurrency(item.price)}</Text>
                <Pressable onPress={() => removeItem(item.id)}>
                  <Text style={styles.removeText}>Remove</Text>
                </Pressable>
              </View>
            </View>
          ))}
        </View>

        <Pressable style={styles.addMore} onPress={() => navigation.goBack()}>
          <Feather name="plus-circle" size={16} color="#c9922a" />
          <Text style={styles.addMoreText}>Add more items</Text>
        </Pressable>

        <View style={styles.summarySection}>
          <View style={styles.summaryRow}>
            <View style={styles.summaryLabelRow}>
              <Feather name="tag" size={14} color="#6b5d4a" />
              <Text style={styles.summaryLabel}>Subtotal</Text>
            </View>
            <Text style={styles.summaryValue}>{formatCurrency(subtotal)}</Text>
          </View>
          <View style={styles.summaryRow}>
            <View style={styles.summaryLabelRow}>
              <Feather name="truck" size={14} color="#6b5d4a" />
              <Text style={styles.summaryLabel}>Delivery fee</Text>
            </View>
            <Text style={styles.summaryValue}>{formatCurrency(deliveryFee)}</Text>
          </View>
          <View style={styles.summaryRow}>
            <View style={styles.summaryLabelRow}>
              <Feather name="box" size={14} color="#6b5d4a" />
              <Text style={styles.summaryLabel}>Container/Processing Fee</Text>
            </View>
            <Text style={styles.summaryValue}>{formatCurrency(processingFee)}</Text>
          </View>
          <View style={styles.summaryRow}>
            <View style={styles.summaryLabelRow}>
              <Feather name="percent" size={14} color="#6b5d4a" />
              <Text style={styles.summaryLabel}>Service Tax</Text>
            </View>
            <Text style={styles.summaryValue}>{formatCurrency(serviceTax)}</Text>
          </View>
          <Pressable style={styles.voucherRow}>
            <Feather name="gift" size={16} color="#c9922a" />
            <Text style={styles.voucherText}>Apply a voucher</Text>
          </Pressable>
        </View>

        <View style={styles.cutleryRow}>
          <View style={styles.cutleryContent}>
            <View style={styles.cutleryTitleRow}>
              <Feather name="coffee" size={16} color="#c9922a" />
              <Text style={styles.cutleryTitle}>Cutlery</Text>
            </View>
            <Text style={styles.cutlerySub}>We won't bring cutlery. Thanks for helping us reduce waste.</Text>
          </View>
          <Switch value={cutlery} onValueChange={setCutlery} />
        </View>

        <View style={styles.totalBar}>
          <Text style={styles.totalLabel}>Total (incl. VAT)</Text>
          <Text style={styles.totalValue}>{formatCurrency(grandTotal)}</Text>
        </View>

        <Pressable style={styles.primaryBtn} onPress={() => navigation.navigate('Checkout')}>
          <Text style={styles.primaryBtnText}>Review payment and address</Text>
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
    paddingBottom: 160,
    maxWidth: 560,
    alignSelf: 'center',
    width: '100%',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginBottom: 14,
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
  closeBtn: {
    width: 36,
    height: 36,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    alignItems: 'center',
    justifyContent: 'center',
  },
  headerTitle: {
    color: '#e8dcc8',
    fontSize: 22,
    fontWeight: '700',
  },
  headerSub: {
    color: '#6b5d4a',
  },
  progressBar: {
    height: 4,
    backgroundColor: '#1a1511',
    borderRadius: 999,
    marginBottom: 16,
    overflow: 'hidden',
  },
  progressFill: {
    height: '100%',
    width: '45%',
    backgroundColor: '#c9922a',
  },
  etaCard: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'center',
    padding: 14,
    borderRadius: 16,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    marginBottom: 16,
  },
  etaIcon: {
    width: 54,
    height: 54,
    borderRadius: 16,
    backgroundColor: 'rgba(201, 146, 42, 0.18)',
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.35)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  etaLabel: {
    color: '#6b5d4a',
    fontSize: 12,
  },
  etaValue: {
    color: '#e8dcc8',
    fontSize: 18,
    fontWeight: '700',
    marginTop: 2,
  },
  etaLink: {
    color: '#c9922a',
    marginTop: 4,
    fontWeight: '600',
  },
  section: {
    gap: 12,
  },
  itemRow: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'center',
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: '#1f1b16',
  },
  qtyBox: {
    width: 44,
    height: 72,
    borderRadius: 10,
    borderWidth: 1,
    borderColor: '#2a2420',
    backgroundColor: '#13110e',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 6,
  },
  qtyText: {
    color: '#e8dcc8',
    fontWeight: '700',
    fontSize: 14,
  },
  itemImageWrap: {
    width: 64,
    height: 64,
    borderRadius: 14,
    backgroundColor: '#1e1a15',
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  itemImage: {
    width: '100%',
    height: '100%',
  },
  itemFallback: {
    color: '#c9922a',
    fontSize: 20,
    fontWeight: '700',
  },
  itemInfo: {
    flex: 1,
  },
  itemName: {
    color: '#e8dcc8',
    fontWeight: '600',
    fontSize: 16,
  },
  itemPrice: {
    color: '#c9922a',
    marginTop: 4,
    fontWeight: '700',
  },
  removeText: {
    color: '#6b5d4a',
    marginTop: 6,
  },
  addMore: {
    marginTop: 12,
    marginBottom: 18,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  addMoreText: {
    color: '#c9922a',
    fontWeight: '600',
  },
  summarySection: {
    gap: 8,
    marginBottom: 16,
  },
  summaryRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  summaryLabelRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  summaryLabel: {
    color: '#6b5d4a',
  },
  summaryValue: {
    color: '#e8dcc8',
    fontWeight: '600',
  },
  voucherRow: {
    marginTop: 8,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  voucherText: {
    color: '#c9922a',
    fontWeight: '600',
  },
  cutleryRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    gap: 12,
    paddingVertical: 16,
    borderTopWidth: 1,
    borderTopColor: '#1f1b16',
    borderBottomWidth: 1,
    borderBottomColor: '#1f1b16',
    marginBottom: 16,
  },
  cutleryContent: {
    flex: 1,
  },
  cutleryTitleRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  cutleryTitle: {
    color: '#e8dcc8',
    fontWeight: '600',
  },
  cutlerySub: {
    color: '#6b5d4a',
    marginTop: 4,
    maxWidth: 260,
  },
  totalBar: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 16,
    paddingTop: 4,
  },
  totalLabel: {
    color: '#e8dcc8',
    fontWeight: '700',
  },
  totalValue: {
    color: '#c9922a',
    fontWeight: '700',
    fontSize: 18,
  },
  primaryBtn: {
    backgroundColor: '#c9922a',
    paddingVertical: 14,
    borderRadius: 14,
    alignItems: 'center',
    marginBottom: 18,
  },
  primaryBtnText: {
    color: '#0e0c0a',
    fontWeight: '700',
  },
  empty: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 20,
    paddingBottom: 72,
  },
  emptyCard: {
    width: '100%',
    maxWidth: 380,
    backgroundColor: '#13110e',
    borderRadius: 28,
    borderWidth: 1,
    borderColor: '#2a2420',
    paddingHorizontal: 24,
    paddingVertical: 28,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOpacity: 0.3,
    shadowRadius: 16,
    shadowOffset: { width: 0, height: 10 },
    elevation: 8,
  },
  emptyIconWrap: {
    width: 68,
    height: 68,
    borderRadius: 22,
    backgroundColor: 'rgba(201, 146, 42, 0.14)',
    borderWidth: 1,
    borderColor: 'rgba(201, 146, 42, 0.3)',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 16,
  },
  emptyEyebrow: {
    color: '#c9922a',
    fontSize: 11,
    fontWeight: '700',
    letterSpacing: 2,
    textTransform: 'uppercase',
    marginBottom: 8,
  },
  emptyTitle: {
    color: '#e8dcc8',
    fontSize: 26,
    fontWeight: '700',
    textAlign: 'center',
  },
  emptySub: {
    color: '#6b5d4a',
    marginTop: 10,
    textAlign: 'center',
    lineHeight: 21,
    maxWidth: 280,
  },
  emptyHints: {
    flexDirection: 'row',
    gap: 10,
    marginTop: 18,
    marginBottom: 20,
    flexWrap: 'wrap',
    justifyContent: 'center',
  },
  emptyHintChip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 999,
    backgroundColor: '#1b1713',
    borderWidth: 1,
    borderColor: '#2a2420',
  },
  emptyHintText: {
    color: '#d9c3a1',
    fontSize: 12,
    fontWeight: '600',
  },
  emptyPrimaryBtn: {
    minWidth: 180,
  },
});
