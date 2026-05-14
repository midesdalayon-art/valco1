import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../models/menu_preview_item.dart';

class CartController extends StateNotifier<Map<int, CartItem>> {
  CartController() : super(const {});

  void addItem(MenuPreviewItem item, {int quantity = 1}) {
    if (!item.isAvailable || quantity <= 0) return;

    final existing = state[item.id];
    state = {
      ...state,
      item.id: existing == null
          ? CartItem(menuItem: item, quantity: quantity)
          : existing.copyWith(
              menuItem: item,
              quantity: existing.quantity + quantity,
            ),
    };
  }

  void setQuantity(MenuPreviewItem item, int quantity) {
    if (quantity <= 0) {
      removeItem(item.id);
      return;
    }

    state = {...state, item.id: CartItem(menuItem: item, quantity: quantity)};
  }

  void increment(int itemId) {
    final existing = state[itemId];
    if (existing == null) return;

    state = {
      ...state,
      itemId: existing.copyWith(quantity: existing.quantity + 1),
    };
  }

  void decrement(int itemId) {
    final existing = state[itemId];
    if (existing == null) return;

    if (existing.quantity <= 1) {
      removeItem(itemId);
      return;
    }

    state = {
      ...state,
      itemId: existing.copyWith(quantity: existing.quantity - 1),
    };
  }

  void removeItem(int itemId) {
    if (!state.containsKey(itemId)) return;
    final next = {...state}..remove(itemId);
    state = next;
  }

  void clear() {
    state = const {};
  }
}

final cartProvider = StateNotifierProvider<CartController, Map<int, CartItem>>(
  (ref) => CartController(),
);

final cartItemsProvider = Provider<List<CartItem>>((ref) {
  return ref.watch(cartProvider).values.toList(growable: false);
});

final cartItemCountProvider = Provider<int>((ref) {
  return ref
      .watch(cartProvider)
      .values
      .fold<int>(0, (count, item) => count + item.quantity);
});

final cartTotalProvider = Provider<double>((ref) {
  return ref
      .watch(cartProvider)
      .values
      .fold<double>(0, (total, item) => total + item.totalPrice);
});
