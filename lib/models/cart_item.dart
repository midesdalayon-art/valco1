import 'menu_preview_item.dart';

class CartItem {
  const CartItem({required this.menuItem, required this.quantity});

  final MenuPreviewItem menuItem;
  final int quantity;

  double get totalPrice => menuItem.price * quantity;

  CartItem copyWith({MenuPreviewItem? menuItem, int? quantity}) {
    return CartItem(
      menuItem: menuItem ?? this.menuItem,
      quantity: quantity ?? this.quantity,
    );
  }
}
