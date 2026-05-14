import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cart_item.dart';
import '../models/menu_preview_item.dart';
import '../state/auth_controller.dart';
import '../state/cart_controller.dart';
import 'login_screen.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key, required this.authController});

  static const routeName = '/cart';

  final AuthController authController;

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class CartScreenArgs {
  const CartScreenArgs({this.autoCheckout = false});

  final bool autoCheckout;
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool _submitting = false;
  String _orderType = 'pickup';
  String _paymentMethod = 'e_wallet';
  final TextEditingController _deliveryAddressController =
      TextEditingController();
  bool _handledAutoCheckout = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_handledAutoCheckout) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! CartScreenArgs || !args.autoCheckout) {
      _handledAutoCheckout = true;
      return;
    }

    _handledAutoCheckout = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final items = ref.read(cartItemsProvider);
      final total = ref.read(cartTotalProvider);
      if (widget.authController.isAuthenticated &&
          widget.authController.token != null) {
        _checkout(items, total);
      }
    });
  }

  @override
  void dispose() {
    _deliveryAddressController.dispose();
    super.dispose();
  }

  Future<void> _checkout(List<CartItem> items, double total) async {
    if (items.isEmpty || _submitting) return;

    if (!widget.authController.isAuthenticated ||
        widget.authController.token == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to continue your order.')),
      );
      Navigator.of(context).pushNamed(
        LoginScreen.routeName,
        arguments: const LoginScreenArgs(
          redirectRouteName: CartScreen.routeName,
          redirectArguments: CartScreenArgs(autoCheckout: true),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _submitting = true);

    try {
      final result = await widget.authController.apiService
          .checkoutCustomerCart(
            token: widget.authController.token!,
            orderType: _orderType,
            deliveryAddress: _orderType == 'delivery'
                ? _deliveryAddressController.text.trim()
                : null,
            paymentMethod: _paymentMethod,
            items: items
                .map(
                  (item) => {
                    'menu_item_id': item.menuItem.id,
                    'quantity': item.quantity,
                  },
                )
                .toList(growable: false),
          );

      ref.read(cartProvider.notifier).clear();

      if (!mounted) return;

      if (result.requiresExternalCheckout) {
        final launched = await launchUrl(
          Uri.parse(result.checkoutUrl!),
          webOnlyWindowName: '_self',
        );

        if (!mounted) return;

        if (!launched) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Order ${result.order.orderNumber} created, but PayMongo could not be opened.',
              ),
            ),
          );
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Continue the PayMongo checkout for order ${result.order.orderNumber}.',
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checkout successful: ${result.order.orderNumber}'),
          ),
        );
      }
      navigator.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_message(error))));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartItemsProvider);
    final total = ref.watch(cartTotalProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF090504),
      appBar: AppBar(
        title: const Text('Cart'),
        backgroundColor: const Color(0xFF130B08),
      ),
      body: SafeArea(
        child: items.isEmpty
            ? const Center(
                child: Text(
                  'Your cart is empty.',
                  style: TextStyle(color: Color(0xFFF5EDE0), fontSize: 18),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _CartLineItem(
                          key: ValueKey<int>(item.menuItem.id),
                          item: item,
                          onIncrement: () => ref
                              .read(cartProvider.notifier)
                              .increment(item.menuItem.id),
                          onDecrement: () => ref
                              .read(cartProvider.notifier)
                              .decrement(item.menuItem.id),
                          onRemove: () => ref
                              .read(cartProvider.notifier)
                              .removeItem(item.menuItem.id),
                        );
                      },
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF130B08),
                          border: Border.all(color: const Color(0x20F5EDE0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _labeledCartInput(
                              label: 'Order Type',
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _orderType,
                                decoration: const InputDecoration(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'pickup',
                                    child: Text('Pickup'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'delivery',
                                    child: Text('Delivery'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _orderType = value);
                                  }
                                },
                              ),
                            ),
                            if (_orderType == 'delivery') ...[
                              _labeledCartInput(
                                label: 'Delivery Address',
                                child: TextField(
                                  controller: _deliveryAddressController,
                                  minLines: 2,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    hintText: 'Street, barangay, city',
                                  ),
                                ),
                              ),
                            ],
                            _labeledCartInput(
                              label: 'Payment Method',
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _paymentMethod,
                                decoration: const InputDecoration(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'e_wallet',
                                    child: Text('E-Wallet'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'cash',
                                    child: Text('Cash'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _paymentMethod = value);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    color: Color(0xFFF5EDE0),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'P ${total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD99A),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _submitting
                                    ? null
                                    : () => _checkout(items, total),
                                icon: const Icon(Icons.shopping_bag_outlined),
                                label: Text(
                                  _submitting ? 'Checking Out...' : 'Checkout',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CartLineItem extends StatelessWidget {
  const _CartLineItem({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final menuItem = item.menuItem;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B100C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x22F5EDE0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 88,
              height: 88,
              child: _CartItemImage(item: menuItem),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menuItem.name,
                  style: const TextStyle(
                    color: Color(0xFFF8EFE4),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'P ${menuItem.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Color(0xFFFFD99A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      onPressed: onDecrement,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        color: Color(0xFFF5EDE0),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: onIncrement,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    TextButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemImage extends StatelessWidget {
  const _CartItemImage({required this.item});

  final MenuPreviewItem item;

  @override
  Widget build(BuildContext context) {
    if (item.imageUrl?.trim().isNotEmpty == true) {
      return Image.network(
        item.imageUrl!,
        key: ValueKey<String>('cart-item-image-${item.id}-${item.imageUrl}'),
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (context, error, stackTrace) =>
            _CartImageFallback(item: item),
      );
    }

    return _CartImageFallback(item: item);
  }
}

class _CartImageFallback extends StatelessWidget {
  const _CartImageFallback({required this.item});

  final MenuPreviewItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF2B1A13),
      alignment: Alignment.center,
      child: Text(
        item.name.isNotEmpty ? item.name.characters.first.toUpperCase() : 'V',
        style: const TextStyle(
          color: Color(0xFFD8A251),
          fontWeight: FontWeight.w900,
          fontSize: 28,
        ),
      ),
    );
  }
}

Widget _labeledCartInput({required String label, required Widget child}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFF5EDE0),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

String _message(Object error) =>
    error.toString().replaceFirst('Exception: ', '');
