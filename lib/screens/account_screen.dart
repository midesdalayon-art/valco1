import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/admin_order.dart';
import '../models/auth_user.dart';
import '../models/menu_preview_item.dart';
import '../services/receipt_printer.dart';
import '../state/auth_controller.dart';
import '../state/cart_controller.dart';
import '../data/valencia_address_catalog.dart';
import 'admin/admin_shell_screen.dart';
import 'barista/barista_shell_screen.dart';
import 'cart_screen.dart';
import 'cashier_shell_screen.dart';
import 'delivery/delivery_shell_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import '../widgets/valencia_address_autocomplete_field.dart';

enum _AccountSection {
  overview('Overview', Icons.dashboard_outlined),
  activeOrders('Active Orders', Icons.local_cafe_outlined),
  orders('Order History', Icons.receipt_long_outlined),
  rewards('Rewards', Icons.card_giftcard_outlined),
  favorites('Favorites', Icons.favorite_border_rounded),
  addresses('Addresses', Icons.location_on_outlined),
  reviews('Reviews', Icons.star_border_rounded),
  notifications('Notifications', Icons.notifications_none_rounded),
  profile('Profile & Security', Icons.person_outline_rounded),
  settings('Settings', Icons.tune_rounded),
  actions('Account Actions', Icons.logout_rounded);

  const _AccountSection(this.label, this.icon);

  final String label;
  final IconData icon;
}

const List<_AccountSection> _primaryAccountSections = [
  _AccountSection.overview,
  _AccountSection.activeOrders,
  _AccountSection.orders,
  _AccountSection.favorites,
  _AccountSection.profile,
];

const List<_AccountSection> _secondaryAccountSections = [
  _AccountSection.rewards,
  _AccountSection.addresses,
  _AccountSection.reviews,
  _AccountSection.notifications,
  _AccountSection.settings,
  _AccountSection.actions,
];

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key, required this.authController});

  static const routeName = '/account';

  final AuthController authController;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<_CustomerAccountData> _future;
  _AccountSection _section = _AccountSection.overview;
  String? _message;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_CustomerAccountData> _load() async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please sign in again.');
    }

    final api = widget.authController.apiService;
    final results = await Future.wait<dynamic>([
      api.fetchCustomerOverview(token),
      api.fetchCustomerActiveOrders(token),
      api.fetchCustomerOrderHistory(token),
      api.fetchCustomerRewards(token),
      api.fetchCustomerAddresses(token),
      api.fetchCustomerFavorites(token),
      api.fetchCustomerReviews(token),
      api.fetchCustomerNotifications(token),
      api.fetchCustomerPreferences(token),
      api.fetchMenuPreview(),
    ]);

    return _CustomerAccountData(
      overview: results[0] as Map<String, dynamic>,
      activeOrders: results[1] as List<AdminOrder>,
      orderHistory: results[2] as List<AdminOrder>,
      rewards: results[3] as Map<String, dynamic>,
      addresses: results[4] as List<Map<String, dynamic>>,
      favorites: results[5] as List<Map<String, dynamic>>,
      reviews: results[6] as Map<String, dynamic>,
      notifications: results[7] as List<Map<String, dynamic>>,
      preferences: results[8] as Map<String, dynamic>,
      menuItems: results[9] as List<MenuPreviewItem>,
    );
  }

  void _reload({String? message}) {
    setState(() {
      _message = message;
      _error = null;
      _future = _load();
    });
  }

  void _showError(Object error) {
    setState(() {
      _error = error.toString().replaceFirst('Exception: ', '');
      _message = null;
    });
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String message,
  ) async {
    try {
      await action();
      _reload(message: message);
    } catch (error) {
      _showError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 720;

    if (!widget.authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (widget.authController.isAdmin ||
        widget.authController.isCashier ||
        widget.authController.isBarista ||
        widget.authController.isDeliveryRider) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(context).pushReplacementNamed(
          widget.authController.isAdmin
              ? AdminShellScreen.routeName
              : widget.authController.isCashier
              ? CashierShellScreen.routeName
              : widget.authController.isBarista
              ? BaristaShellScreen.routeName
              : DeliveryShellScreen.routeName,
        );
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF090504),
      // Keep the page responsive when the keyboard opens on mobile.
      resizeToAvoidBottomInset: true,
      drawer: isMobile
          ? Drawer(
              backgroundColor: const Color(0xFF120A07),
              width: math.min(screenWidth * 0.88, 340),
              child: SafeArea(
                child: _AccountDrawer(
                  user: user,
                  selected: _section,
                  onSelect: (section) {
                    setState(() => _section = section);
                    Navigator.of(context).pop();
                  },
                  onLogout: () async {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    await widget.authController.logout();
                    if (!mounted) return;
                    navigator.pushNamedAndRemoveUntil('/', (route) => false);
                  },
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: FutureBuilder<_CustomerAccountData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _AccountFailure(
                message: snapshot.error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
                onRetry: () => _reload(),
              );
            }

            final data = snapshot.data!;
            final currentUser = AuthUser.fromJson(
              data.overview['user'] as Map<String, dynamic>? ?? {},
            );

            return LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 1024;
                final isTablet =
                    constraints.maxWidth >= 720 && constraints.maxWidth <= 1024;
                final content = _buildSection(data, currentUser);

                return Column(
                  children: [
                    _AccountHeader(
                      user: currentUser,
                      compact: isMobile,
                      onMenu: isMobile
                          ? () => _scaffoldKey.currentState?.openDrawer()
                          : null,
                      onCart: () =>
                          Navigator.of(context).pushNamed(CartScreen.routeName),
                      onHome: () => Navigator.of(
                        context,
                      ).pushNamedAndRemoveUntil('/', (route) => false),
                    ),
                    if (_message != null || _error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: _FeedbackBanner(
                          message: _message ?? _error!,
                          isError: _error != null,
                        ),
                      ),
                    Expanded(
                      child: isDesktop
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 280,
                                  child: _SectionRail(
                                    selected: _section,
                                    onSelect: (section) =>
                                        setState(() => _section = section),
                                  ),
                                ),
                                Expanded(child: content),
                              ],
                            )
                          : Column(
                              children: [
                                if (isTablet)
                                  _SectionChips(
                                    selected: _section,
                                    onSelect: (section) =>
                                        setState(() => _section = section),
                                  ),
                                Expanded(child: content),
                              ],
                            ),
                    ),
                    if (isMobile)
                      _AccountBottomNavigation(
                        selected: _primarySectionIndex(_section),
                        onSelected: (index) {
                          setState(() {
                            _section = _primaryAccountSections[index];
                          });
                        },
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSection(_CustomerAccountData data, AuthUser user) {
    final token = widget.authController.token!;
    final api = widget.authController.apiService;
    final historyOrders = data.orderHistory
        .where(_isPastCustomerOrder)
        .toList(growable: false);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: switch (_section) {
          _AccountSection.overview => _OverviewSection(
            key: const ValueKey('overview'),
            data: data,
            user: user,
            onSelect: (section) => setState(() => _section = section),
            onBrowseMenu: () =>
                Navigator.of(context).pushNamed(HomeScreen.routeName),
            onSaveFavorite: (menuItemId) => _runAction(
              () => api.saveCustomerFavorite(
                token: token,
                menuItemId: menuItemId,
              ),
              'Menu item saved to favorites.',
            ),
            onQuickOrder:
                (
                  menuItemId,
                  quantity,
                  orderType,
                  notes,
                  deliveryAddress,
                ) => _runAction(
                  () async {
                    await api.createCustomerQuickOrder(
                      token: token,
                      menuItemId: menuItemId,
                      quantity: quantity,
                      orderType: orderType,
                      notes: notes,
                      deliveryAddress: deliveryAddress,
                    );
                  },
                  'Order placed successfully and added to your active orders.',
                ),
            onAddToCart: (item) {
              ref.read(cartProvider.notifier).addItem(item);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${item.name} added to cart')),
              );
            },
            onReorder: historyOrders.isEmpty
                ? null
                : () => _runAction(() async {
                    await api.reorderCustomerOrder(
                      token: token,
                      orderId: historyOrders.first.id,
                    );
                  }, 'Your last order was added as a new pending order.'),
          ),
          _AccountSection.activeOrders => _OrdersSection(
            key: const ValueKey('active'),
            title: 'Active Orders / Tracking',
            orders: data.activeOrders,
            isActive: true,
            onReceipt: _openOrderReceipt,
            onTrack: _openOrderTracking,
            onReorder: (order) => _runAction(() async {
              await api.reorderCustomerOrder(token: token, orderId: order.id);
            }, 'Reorder created as a new pending order.'),
          ),
          _AccountSection.orders => _OrdersSection(
            key: const ValueKey('history'),
            title: 'Order History',
            orders: historyOrders,
            isActive: false,
            onReceipt: _openOrderReceipt,
            onReorder: (order) => _runAction(() async {
              await api.reorderCustomerOrder(token: token, orderId: order.id);
            }, 'Reorder created as a new pending order.'),
          ),
          _AccountSection.rewards => _RewardsSection(
            key: const ValueKey('rewards'),
            rewards: data.rewards,
            onRedeem: (id) => _runAction(
              () => api.redeemCustomerReward(token: token, id: id),
              'Reward redeemed.',
            ),
          ),
          _AccountSection.favorites => _FavoritesSection(
            key: const ValueKey('favorites'),
            favorites: data.favorites,
            menuItems: data.menuItems,
            onAddToCart: (item) {
              ref.read(cartProvider.notifier).addItem(item);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${item.name} added to cart')),
              );
            },
            onBuyNow: (item) {
              ref.read(cartProvider.notifier).addItem(item);
              Navigator.of(context).pushNamed(CartScreen.routeName);
            },
            onAdd: (menuItemId, notes) => _runAction(
              () => api.saveCustomerFavorite(
                token: token,
                menuItemId: menuItemId,
                customizationNotes: notes,
              ),
              'Favorite saved.',
            ),
            onRemove: (id) => _runAction(
              () => api.deleteCustomerFavorite(token: token, id: id),
              'Favorite removed.',
            ),
          ),
          _AccountSection.addresses => _AddressesSection(
            key: const ValueKey('addresses'),
            addresses: data.addresses,
            onSave: (payload, id) => _runAction(() async {
              await api.saveCustomerAddress(
                token: token,
                id: id,
                payload: payload,
              );
            }, id == null ? 'Address added.' : 'Address updated.'),
            onDelete: (id) => _runAction(
              () => api.deleteCustomerAddress(token: token, id: id),
              'Address deleted.',
            ),
            onDefault: (id) => _runAction(
              () => api.setDefaultCustomerAddress(token: token, id: id),
              'Default address updated.',
            ),
          ),
          _AccountSection.reviews => _ReviewsSection(
            key: const ValueKey('reviews'),
            reviewsData: data.reviews,
            onSave: (id, orderId, rating, comment) => _runAction(
              () => api.saveCustomerReview(
                token: token,
                id: id,
                orderId: orderId,
                rating: rating,
                comment: comment,
              ),
              id == null ? 'Review submitted.' : 'Review updated.',
            ),
            onDelete: (id) => _runAction(
              () => api.deleteCustomerReview(token: token, id: id),
              'Review deleted.',
            ),
          ),
          _AccountSection.notifications => _NotificationsSection(
            key: const ValueKey('notifications'),
            notifications: data.notifications,
            onRead: (id) => _runAction(
              () => api.readCustomerNotification(token: token, id: id),
              'Notification marked as read.',
            ),
            onReadAll: () => _runAction(
              () => api.readAllCustomerNotifications(token),
              'All notifications marked as read.',
            ),
            onClear: () => _runAction(
              () => api.clearCustomerNotifications(token),
              'Notifications cleared.',
            ),
          ),
          _AccountSection.profile => _ProfileSecuritySection(
            key: const ValueKey('profile'),
            user: user,
            authController: widget.authController,
            onProfileSaved: () => _reload(message: 'Profile updated.'),
            onPasswordSaved: (current, next, confirm) => _runAction(
              () => api.changeCustomerPassword(
                token: token,
                currentPassword: current,
                newPassword: next,
                newPasswordConfirmation: confirm,
              ),
              'Password updated successfully.',
            ),
          ),
          _AccountSection.settings => _SettingsSection(
            key: const ValueKey('settings'),
            preferences: data.preferences,
            onSave: (payload) => _runAction(() async {
              await api.updateCustomerPreferences(
                token: token,
                payload: payload,
              );
            }, 'Preferences saved.'),
          ),
          _AccountSection.actions => _AccountActionsSection(
            key: const ValueKey('actions'),
            isBusy: widget.authController.isBusy,
            onLogout: () async {
              await widget.authController.logout();
              if (mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
            onRequest: (type, reason) => _runAction(
              () => api.submitCustomerAccountAction(
                token: token,
                type: type,
                reason: reason,
              ),
              'Your request was submitted.',
            ),
          ),
        },
      ),
    );
  }

  Future<void> _openOrderReceipt(AdminOrder order) async {
    await _showOrderDetailsSheet(order, focusTracking: false);
  }

  Future<void> _openOrderTracking(AdminOrder order) async {
    await _showOrderDetailsSheet(order, focusTracking: true);
  }

  Future<void> _showOrderDetailsSheet(
    AdminOrder order, {
    required bool focusTracking,
  }) async {
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrderDetailsSheet(
        order: order,
        focusTracking: focusTracking,
        onPrint: kIsWeb
            ? () async {
                try {
                  await printReceipt(order);
                } catch (error) {
                  if (mounted) {
                    _showError(error);
                  }
                }
              }
            : null,
      ),
    );
  }
}

class _CustomerAccountData {
  const _CustomerAccountData({
    required this.overview,
    required this.activeOrders,
    required this.orderHistory,
    required this.rewards,
    required this.addresses,
    required this.favorites,
    required this.reviews,
    required this.notifications,
    required this.preferences,
    required this.menuItems,
  });

  final Map<String, dynamic> overview;
  final List<AdminOrder> activeOrders;
  final List<AdminOrder> orderHistory;
  final Map<String, dynamic> rewards;
  final List<Map<String, dynamic>> addresses;
  final List<Map<String, dynamic>> favorites;
  final Map<String, dynamic> reviews;
  final List<Map<String, dynamic>> notifications;
  final Map<String, dynamic> preferences;
  final List<MenuPreviewItem> menuItems;
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.user,
    required this.onHome,
    required this.onCart,
    this.onMenu,
    this.compact = false,
  });

  final AuthUser user;
  final VoidCallback onHome;
  final VoidCallback onCart;
  final VoidCallback? onMenu;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 20,
        18,
        compact ? 16 : 20,
        18,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (onMenu != null)
            IconButton(
              onPressed: onMenu,
              icon: const Icon(Icons.menu_rounded),
              color: const Color(0xFFD8A251),
              tooltip: 'Open account navigation',
            ),
          CircleAvatar(
            radius: compact ? 24 : 28,
            backgroundColor: const Color(0xFFD8A251),
            backgroundImage: user.profilePhotoUrl?.isNotEmpty == true
                ? NetworkImage(user.profilePhotoUrl!)
                : null,
            child: user.profilePhotoUrl?.isNotEmpty == true
                ? null
                : Text(
                    user.name.isEmpty ? 'V' : user.name[0].toUpperCase(),
                    style: TextStyle(
                      color: const Color(0xFF160C08),
                      fontWeight: FontWeight.w900,
                      fontSize: compact ? 18 : 22,
                    ),
                  ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: compact ? 220 : 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Valco Cafe Account',
                  style: TextStyle(
                    color: Color(0xFFD8A251),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFFF7EEE3),
                    fontSize: compact ? 22 : 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onHome,
            icon: const Icon(Icons.home_outlined),
            label: const Text('Home'),
          ),
          _AccountCartButton(onPressed: onCart),
        ],
      ),
    );
  }
}

class _AccountDrawer extends StatelessWidget {
  const _AccountDrawer({
    required this.user,
    required this.selected,
    required this.onSelect,
    required this.onLogout,
  });

  final AuthUser user;
  final _AccountSection selected;
  final ValueChanged<_AccountSection> onSelect;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF130B08), Color(0xFF090504)],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          _DrawerProfileCard(user: user),
          const SizedBox(height: 18),
          const _DrawerGroupLabel('Primary'),
          for (final section in _primaryAccountSections)
            _AccountDrawerTile(
              section: section,
              selected: selected == section,
              onTap: () => onSelect(section),
            ),
          const SizedBox(height: 14),
          const _DrawerGroupLabel('More'),
          for (final section in _secondaryAccountSections)
            _AccountDrawerTile(
              section: section,
              selected: selected == section,
              onTap: () => onSelect(section),
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _DrawerProfileCard extends StatelessWidget {
  const _DrawerProfileCard({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A100C),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x22F5EDE0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFD8A251),
            backgroundImage: user.profilePhotoUrl?.isNotEmpty == true
                ? NetworkImage(user.profilePhotoUrl!)
                : null,
            child: user.profilePhotoUrl?.isNotEmpty == true
                ? null
                : Text(
                    user.name.isEmpty ? 'V' : user.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF120A07),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Customer Account',
                  style: TextStyle(
                    color: Color(0xFFD8A251),
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFF8EFE4),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xBFF5EDE0)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerGroupLabel extends StatelessWidget {
  const _DrawerGroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Color(0xB3D8A251),
          letterSpacing: 2.2,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AccountDrawerTile extends StatelessWidget {
  const _AccountDrawerTile({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  final _AccountSection section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFD8A251) : const Color(0xFF1A100C),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? Colors.transparent : const Color(0x22F5EDE0),
            ),
          ),
          child: Row(
            children: [
              Icon(
                section.icon,
                color: selected
                    ? const Color(0xFF120A07)
                    : const Color(0xFFD8A251),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  section.label,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF120A07)
                        : const Color(0xFFF8EFE4),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountBottomNavigation extends StatelessWidget {
  const _AccountBottomNavigation({
    required this.selected,
    required this.onSelected,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xCC140B08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x22F5EDE0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 26,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (
                    var index = 0;
                    index < _primaryAccountSections.length;
                    index++
                  )
                    Expanded(
                      child: _AccountNavButton(
                        label: _primaryAccountSections[index].label,
                        icon: _primaryAccountSections[index].icon,
                        selected: index == selected,
                        onTap: () => onSelected(index),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountNavButton extends StatelessWidget {
  const _AccountNavButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0x26D8A251) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0x55D8A251) : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected
                  ? const Color(0xFFFFD99A)
                  : const Color(0xBFF5EDE0),
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? const Color(0xFFFFD99A)
                    : const Color(0xBFF5EDE0),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionRail extends StatelessWidget {
  const _SectionRail({required this.selected, required this.onSelect});

  final _AccountSection selected;
  final ValueChanged<_AccountSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 10, 24),
      children: [
        for (final section in _AccountSection.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SectionButton(
              section: section,
              selected: selected == section,
              onTap: () => onSelect(section),
            ),
          ),
      ],
    );
  }
}

class _AccountCartButton extends ConsumerWidget {
  const _AccountCartButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartItemCountProvider);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onPressed,
          tooltip: 'Open cart',
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF160D0A),
            foregroundColor: const Color(0xFFD8A251),
            side: const BorderSide(color: Color(0x22F5EDE0)),
            minimumSize: const Size(44, 44),
          ),
          icon: const Icon(Icons.shopping_cart_outlined),
        ),
        if (count > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFD8A251),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Color(0xFF160D0A),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionChips extends StatelessWidget {
  const _SectionChips({required this.selected, required this.onSelect});

  final _AccountSection selected;
  final ValueChanged<_AccountSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final section in _AccountSection.values)
            ChoiceChip(
              selected: selected == section,
              avatar: Icon(section.icon, size: 18),
              label: Text(section.label),
              onSelected: (_) => onSelect(section),
            ),
        ],
      ),
    );
  }
}

class _SectionButton extends StatelessWidget {
  const _SectionButton({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  final _AccountSection section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFD8A251) : const Color(0xFF160D0A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Colors.transparent : const Color(0x22F5EDE0),
          ),
        ),
        child: Row(
          children: [
            Icon(
              section.icon,
              color: selected
                  ? const Color(0xFF160D0A)
                  : const Color(0xFFD8A251),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                section.label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFF160D0A)
                      : const Color(0xFFF5EDE0),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewSection extends StatefulWidget {
  const _OverviewSection({
    super.key,
    required this.data,
    required this.user,
    required this.onSelect,
    required this.onBrowseMenu,
    required this.onSaveFavorite,
    required this.onAddToCart,
    required this.onQuickOrder,
    required this.onReorder,
  });

  final _CustomerAccountData data;
  final AuthUser user;
  final ValueChanged<_AccountSection> onSelect;
  final VoidCallback onBrowseMenu;
  final Future<void> Function(int menuItemId) onSaveFavorite;
  final ValueChanged<MenuPreviewItem> onAddToCart;
  final Future<void> Function(
    int menuItemId,
    int quantity,
    String orderType,
    String? notes,
    String? deliveryAddress,
  )
  onQuickOrder;
  final VoidCallback? onReorder;

  @override
  State<_OverviewSection> createState() => _OverviewSectionState();
}

class _OverviewSectionState extends State<_OverviewSection> {
  static const int _searchThreshold = 8;

  int? _selectedCategoryId;
  late final TextEditingController _searchController;
  String _searchTerm = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final width = MediaQuery.sizeOf(context).width;
    final activeMenuItems = data.menuItems
        .where((item) => item.isAvailable)
        .toList(growable: false);
    final categoryById = <int, _OverviewCategoryFilter>{};
    for (final item in activeMenuItems) {
      final categoryId = item.categoryId;
      final categoryName = item.categoryName?.trim();
      if (categoryId == null || categoryName == null || categoryName.isEmpty) {
        continue;
      }

      categoryById.putIfAbsent(
        categoryId,
        () => _OverviewCategoryFilter(id: categoryId, name: categoryName),
      );
    }
    final categories = categoryById.values.toList(growable: false)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final showCategoryFilters = categories.length > 1;
    final showSearch = activeMenuItems.length > _searchThreshold;
    final normalizedSearch = _searchTerm.trim().toLowerCase();
    final filteredMenuItems = activeMenuItems
        .where((item) {
          final matchesCategory =
              _selectedCategoryId == null ||
              item.categoryId == _selectedCategoryId;
          if (!matchesCategory) return false;
          if (normalizedSearch.isEmpty) return true;

          return item.name.toLowerCase().contains(normalizedSearch) ||
              (item.description?.toLowerCase().contains(normalizedSearch) ??
                  false) ||
              (item.categoryName?.toLowerCase().contains(normalizedSearch) ??
                  false);
        })
        .toList(growable: false);
    final menuCardWidth = width >= 1440
        ? 288.0
        : width >= 1180
        ? 280.0
        : width >= 900
        ? 260.0
        : width >= 680
        ? 240.0
        : double.infinity;

    return _SectionCard(
      title: 'Available Menu Items',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Browse the same active public menu shown on the homepage and jump straight back into ordering.',
            style: const TextStyle(color: Color(0xBFF5EDE0), height: 1.45),
          ),
          const SizedBox(height: 14),
          if (showCategoryFilters) ...[
            const Text(
              'Filter by category',
              style: TextStyle(
                color: Color(0xB3D8A251),
                fontSize: 12,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  selected: _selectedCategoryId == null,
                  label: const Text('All'),
                  onSelected: (_) {
                    setState(() => _selectedCategoryId = null);
                  },
                ),
                for (final category in categories)
                  ChoiceChip(
                    selected: _selectedCategoryId == category.id,
                    label: Text(category.name),
                    onSelected: (_) {
                      setState(() => _selectedCategoryId = category.id);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (showSearch) ...[
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchTerm = value),
              decoration: InputDecoration(
                hintText: 'Search menu items',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchTerm.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchTerm = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (activeMenuItems.isEmpty)
            const _EmptyState(
              icon: Icons.local_cafe_outlined,
              title: 'Menu preview unavailable',
              message:
                  'Available items will appear here when the menu is loaded.',
            )
          else if (filteredMenuItems.isEmpty)
            const _EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No menu items found',
              message:
                  'Try a different search term or switch categories to see more active items.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final maxCardWidth = menuCardWidth == double.infinity
                    ? constraints.maxWidth
                    : menuCardWidth;

                if (width < 760) {
                  // The menu cards need their natural height on phones.
                  // The old fixed-aspect grid forced them into shorter cells,
                  // which caused the bottom overflow when button rows wrapped.
                  return ListView.separated(
                    key: ValueKey<int?>(_selectedCategoryId),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredMenuItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filteredMenuItems[index];
                      return _OverviewMenuCard(
                        key: ValueKey<int>(item.id),
                        item: item,
                        onBuyNow: () async {
                          widget.onAddToCart(item);
                          if (!context.mounted) return;
                          Navigator.of(context).pushNamed(CartScreen.routeName);
                        },
                        onAddToCart: () => widget.onAddToCart(item),
                        onFavorite: () => widget.onSaveFavorite(item.id),
                      );
                    },
                  );
                }

                return Wrap(
                  key: ValueKey<int?>(_selectedCategoryId),
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final item in filteredMenuItems)
                      SizedBox(
                        key: ValueKey<int>(item.id),
                        width: maxCardWidth,
                        child: _OverviewMenuCard(
                          key: ValueKey<int>(item.id),
                          item: item,
                          onBuyNow: () async {
                            widget.onAddToCart(item);
                            if (!context.mounted) return;
                            Navigator.of(
                              context,
                            ).pushNamed(CartScreen.routeName);
                          },
                          onAddToCart: () => widget.onAddToCart(item),
                          onFavorite: () => widget.onSaveFavorite(item.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: widget.onBrowseMenu,
              icon: const Icon(Icons.restaurant_menu_outlined),
              label: const Text('Browse Full Menu'),
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: widget.onBrowseMenu,
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Order More'),
              ),
              FilledButton.icon(
                onPressed: () => widget.onSelect(_AccountSection.activeOrders),
                icon: const Icon(Icons.track_changes_rounded),
                label: const Text('Track Order'),
              ),
              FilledButton.icon(
                onPressed: widget.onReorder,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Reorder Last Order'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelect(_AccountSection.rewards),
                icon: const Icon(Icons.card_giftcard_outlined),
                label: const Text('Redeem Rewards'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onSelect(_AccountSection.profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profile'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewCategoryFilter {
  const _OverviewCategoryFilter({required this.id, required this.name});

  final int id;
  final String name;
}

class _OverviewMenuCard extends StatelessWidget {
  const _OverviewMenuCard({
    super.key,
    required this.item,
    required this.onBuyNow,
    required this.onAddToCart,
    required this.onFavorite,
  });

  final MenuPreviewItem item;
  final Future<void> Function() onBuyNow;
  final VoidCallback onAddToCart;
  final Future<void> Function() onFavorite;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final useSplitSecondaryActions = cardWidth >= 360;

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF21130E),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x22F5EDE0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: AspectRatio(
                  aspectRatio: cardWidth < 320 ? 16 / 9 : 4 / 3,
                  child: item.imageUrl?.trim().isNotEmpty == true
                      ? Image.network(
                          key: ValueKey<String>(
                            'overview-menu-image-${item.id}-${item.imageUrl}',
                          ),
                          item.imageUrl!,
                          fit: BoxFit.cover,
                          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                          errorBuilder: (context, error, stackTrace) =>
                              _AccountMenuImageFallback(item: item),
                        )
                      : _AccountMenuImageFallback(item: item),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (item.categoryName?.isNotEmpty ?? false)
                                ? item.categoryName!.toUpperCase()
                                : 'MENU ITEM',
                            style: const TextStyle(
                              color: Color(0xB3D8A251),
                              fontSize: 11,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const _AvailabilityPill(),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF8EFE4),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.description?.trim().isNotEmpty == true
                          ? item.description!
                          : 'Freshly available to order from your customer account.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xBFF5EDE0),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _currency(item.price),
                      style: const TextStyle(
                        color: Color(0xFFFFD99A),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: item.isAvailable ? onAddToCart : null,
                          icon: const Icon(Icons.add_shopping_cart_rounded),
                          label: const Text('Add to Cart'),
                        ),
                        const SizedBox(height: 10),
                        if (useSplitSecondaryActions)
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () async => onBuyNow(),
                                  icon: const Icon(Icons.shopping_bag_outlined),
                                  label: const Text('Buy Now'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async => onFavorite(),
                                  icon: const Icon(
                                    Icons.favorite_border_rounded,
                                  ),
                                  label: const Text('Favorite'),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          FilledButton.icon(
                            onPressed: () async => onBuyNow(),
                            icon: const Icon(Icons.shopping_bag_outlined),
                            label: const Text('Buy Now'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () async => onFavorite(),
                            icon: const Icon(Icons.favorite_border_rounded),
                            label: const Text('Favorite'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AccountMenuImageFallback extends StatelessWidget {
  const _AccountMenuImageFallback({required this.item});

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
          fontSize: 40,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x1DD4A04A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x55D4A04A)),
      ),
      child: const Text(
        'Available',
        style: TextStyle(
          color: Color(0xFFFFD99A),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _OrderDetailsSheet extends StatelessWidget {
  const _OrderDetailsSheet({
    required this.order,
    required this.focusTracking,
    this.onPrint,
  });

  final AdminOrder order;
  final bool focusTracking;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    final date = order.orderedAt ?? order.createdAt;
    final payment = order.payments.isNotEmpty ? order.payments.last : null;
    final tracking = order.proofOfDelivery;
    final totalItems = order.items.fold<int>(
      0,
      (count, item) => count + item.quantity,
    );
    final status = _formatEnum(order.status);
    final paymentStatus = _formatEnum(order.paymentStatus);

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.68,
      maxChildSize: 0.96,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF120A07),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: Color(0x22F5EDE0))),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0x44F5EDE0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    focusTracking ? 'Track Order' : 'Receipt Preview',
                    style: const TextStyle(
                      color: Color(0xFFF8EFE4),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.orderNumber,
                    style: const TextStyle(
                      color: Color(0xFFD8A251),
                      fontSize: 13,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MiniMetaCard(
                    title: 'Summary',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniInfoChip(label: 'Status', value: status),
                        _MiniInfoChip(
                          label: 'Payment',
                          value: paymentStatus.isEmpty
                              ? _formatEnum(order.paymentMethod)
                              : paymentStatus,
                        ),
                        _MiniInfoChip(
                          label: 'Type',
                          value: _formatEnum(
                            order.fulfillmentType ?? order.orderType,
                          ),
                        ),
                        _MiniInfoChip(
                          label: 'Total',
                          value: _currency(order.total),
                        ),
                        _MiniInfoChip(label: 'Items', value: '$totalItems'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MiniMetaCard(
                    title: 'Order Details',
                    child: Column(
                      children: [
                        _ReceiptMetaRow(
                          label: 'Order Code',
                          value: order.orderNumber,
                        ),
                        _ReceiptMetaRow(
                          label: 'Date',
                          value: _formatDateTime(date),
                        ),
                        _ReceiptMetaRow(
                          label: 'Payment Method',
                          value: _formatEnum(
                            payment?.method ?? order.paymentMethod,
                          ),
                        ),
                        _ReceiptMetaRow(
                          label: 'Payment Reference',
                          value:
                              payment?.referenceNumber ??
                              order.paymentReference ??
                              '-',
                        ),
                        if ((order.deliveryAddress ?? '').isNotEmpty)
                          _ReceiptMetaRow(
                            label: 'Delivery Address',
                            value: order.deliveryAddress!,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MiniMetaCard(
                    title: focusTracking ? 'Tracking' : 'Items',
                    child: focusTracking
                        ? Column(
                            children: [
                              _TrackingRow(
                                label: 'Current Status',
                                value: _formatEnum(order.status),
                                tone: const Color(0xFFD8A251),
                              ),
                              if ((order.preparationStatus ?? '').isNotEmpty)
                                _TrackingRow(
                                  label: 'Preparation',
                                  value: _formatEnum(order.preparationStatus),
                                  tone: const Color(0xFFF0C878),
                                ),
                              if (order.deliveryStatus?.isNotEmpty == true)
                                _TrackingRow(
                                  label: 'Delivery Status',
                                  value: _formatEnum(order.deliveryStatus),
                                  tone: const Color(0xFFF0C878),
                                ),
                              if (tracking != null)
                                _TrackingRow(
                                  label: 'Proof',
                                  value: [tracking.receiverName, tracking.note]
                                      .where(
                                        (value) =>
                                            value != null &&
                                            value.trim().isNotEmpty,
                                      )
                                      .join(' · '),
                                  tone: const Color(0xFFF0C878),
                                ),
                              if ((order.deliveryTimeline).isNotEmpty) ...[
                                const SizedBox(height: 8),
                                for (final entry in order.deliveryTimeline)
                                  _TimelineEntryTile(entry: entry),
                              ],
                            ],
                          )
                        : Column(
                            children: [
                              for (final item in order.items)
                                _ReceiptItemTile(item: item),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  _MiniMetaCard(
                    title: 'Totals',
                    child: Column(
                      children: [
                        _ReceiptAmountRow(
                          label: 'Subtotal',
                          value: _currency(order.subtotal),
                        ),
                        if (order.deliveryFee > 0)
                          _ReceiptAmountRow(
                            label: 'Delivery Fee',
                            value: _currency(order.deliveryFee),
                          ),
                        _ReceiptAmountRow(
                          label: 'Total',
                          value: _currency(order.total),
                          emphasized: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: onPrint,
                        icon: const Icon(Icons.print_outlined),
                        label: Text(
                          onPrint == null ? 'Web Only' : 'Print Receipt',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Close'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniMetaCard extends StatelessWidget {
  const _MiniMetaCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A100C),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x20F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFF8EFE4),
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MiniInfoChip extends StatelessWidget {
  const _MiniInfoChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF241612),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x22F5EDE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xB3D8A251),
              fontSize: 10,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFF8EFE4),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingRow extends StatelessWidget {
  const _TrackingRow({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xBFF5EDE0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Flexible(
            flex: 2,
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.right,
              style: TextStyle(color: tone, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntryTile extends StatelessWidget {
  const _TimelineEntryTile({required this.entry});

  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final label = entry['label']?.toString() ?? 'Update';
    final timestamp = entry['timestamp']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF241612),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.fiber_manual_record,
            size: 10,
            color: Color(0xFFD8A251),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF8EFE4),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _formatDateTime(DateTime.tryParse(timestamp)),
            style: const TextStyle(color: Color(0xBFF5EDE0), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItemTile extends StatelessWidget {
  const _ReceiptItemTile({required this.item});

  final AdminOrderItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '${item.quantity} x ${item.itemName}',
              style: const TextStyle(
                color: Color(0xFFF8EFE4),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _currency(item.lineTotal),
            style: const TextStyle(
              color: Color(0xFFFFD99A),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptMetaRow extends StatelessWidget {
  const _ReceiptMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xBFF5EDE0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 2,
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFFF8EFE4),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptAmountRow extends StatelessWidget {
  const _ReceiptAmountRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: emphasized
                    ? const Color(0xFFF8EFE4)
                    : const Color(0xBFF5EDE0),
                fontWeight: emphasized ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: emphasized
                  ? const Color(0xFFFFD99A)
                  : const Color(0xFFF8EFE4),
              fontWeight: FontWeight.w900,
              fontSize: emphasized ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickOrderDialog extends StatefulWidget {
  const _QuickOrderDialog({required this.item, required this.addresses});

  final MenuPreviewItem item;
  final List<Map<String, dynamic>> addresses;

  @override
  State<_QuickOrderDialog> createState() => _QuickOrderDialogState();
}

class _QuickOrderDialogState extends State<_QuickOrderDialog> {
  int _quantity = 1;
  String _orderType = 'pickup';
  String? _selectedAddress;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    final defaultAddress = widget.addresses
        .cast<Map<String, dynamic>?>()
        .firstWhere(
          (entry) => entry?['is_default'] == true,
          orElse: () =>
              widget.addresses.isNotEmpty ? widget.addresses.first : null,
        );
    _selectedAddress = defaultAddress?['full_address']?.toString();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.item.price * _quantity;
    final maxDialogWidth = MediaQuery.sizeOf(context).width < 480
        ? MediaQuery.sizeOf(context).width - 48
        : 420.0;

    return AlertDialog(
      title: Text('Order ${widget.item.name}'),
      content: SizedBox(
        width: maxDialogWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Price: ${_currency(widget.item.price)} each',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('Quantity'),
                const Spacer(),
                IconButton(
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity -= 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_quantity',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _quantity += 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _labeledInput(
              label: 'Order Type',
              labelColor: _lightFieldLabelColor,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _orderType,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(value: 'pickup', child: Text('Pickup')),
                  DropdownMenuItem(value: 'delivery', child: Text('Delivery')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _orderType = value);
                  }
                },
              ),
            ),
            if (_orderType == 'delivery') ...[
              _labeledInput(
                label: 'Delivery Address',
                labelColor: _lightFieldLabelColor,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedAddress,
                  decoration: const InputDecoration(),
                  items: widget.addresses
                      .map(
                        (address) => DropdownMenuItem<String>(
                          value: address['full_address']?.toString() ?? '',
                          child: Text(
                            '${address['label'] ?? 'Address'}: ${address['full_address'] ?? ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _selectedAddress = value),
                ),
              ),
            ],
            _labeledInput(
              label: 'Order Notes',
              labelColor: _lightFieldLabelColor,
              child: TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Optional special instructions',
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Total: ${_currency(total)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              _orderType == 'delivery' &&
                  (_selectedAddress == null || _selectedAddress!.isEmpty)
              ? null
              : () {
                  Navigator.of(context).pop(
                    _QuickOrderResult(
                      quantity: _quantity,
                      orderType: _orderType,
                      notes: _notesController.text.trim().isEmpty
                          ? null
                          : _notesController.text.trim(),
                      deliveryAddress: _orderType == 'delivery'
                          ? _selectedAddress
                          : null,
                    ),
                  );
                },
          child: const Text('Place Order'),
        ),
      ],
    );
  }
}

class _QuickOrderResult {
  const _QuickOrderResult({
    required this.quantity,
    required this.orderType,
    this.notes,
    this.deliveryAddress,
  });

  final int quantity;
  final String orderType;
  final String? notes;
  final String? deliveryAddress;
}

class _OrdersSection extends StatelessWidget {
  const _OrdersSection({
    super.key,
    required this.title,
    required this.orders,
    required this.isActive,
    required this.onReceipt,
    this.onTrack,
    required this.onReorder,
  });

  final String title;
  final List<AdminOrder> orders;
  final bool isActive;
  final ValueChanged<AdminOrder> onReceipt;
  final ValueChanged<AdminOrder>? onTrack;
  final ValueChanged<AdminOrder> onReorder;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: title,
      subtitle: isActive
          ? 'Follow preparation, pickup, and delivery progress.'
          : 'Review receipts and quickly reorder your favorites.',
      child: orders.isEmpty
          ? _EmptyState(
              icon: isActive
                  ? Icons.local_cafe_outlined
                  : Icons.receipt_long_outlined,
              title: isActive ? 'No active orders' : 'No order history yet',
              message: isActive
                  ? 'Current orders will appear here as soon as you place one.'
                  : 'After your first order, receipts and reorder actions will show here.',
            )
          : Column(
              children: [
                for (final order in orders)
                  _OrderCard(
                    order: order,
                    isActive: isActive,
                    onReceipt: () => onReceipt(order),
                    onTrack: onTrack == null ? null : () => onTrack!(order),
                    onReorder: () => onReorder(order),
                  ),
              ],
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.isActive,
    required this.onReceipt,
    this.onTrack,
    required this.onReorder,
  });

  final AdminOrder order;
  final bool isActive;
  final VoidCallback onReceipt;
  final VoidCallback? onTrack;
  final VoidCallback onReorder;

  @override
  Widget build(BuildContext context) {
    final progress = _statusProgress(order.status);
    final date = order.orderedAt ?? order.createdAt;

    return _SoftPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.orderNumber,
                  style: const TextStyle(
                    color: Color(0xFFF9EFE5),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StatusPill(order.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              _formatDateTime(date),
              _formatEnum(order.fulfillmentType ?? order.orderType),
              _formatEnum(order.paymentMethod),
              _formatEnum(order.paymentStatus),
            ].where((item) => item.isNotEmpty).join(' · '),
            style: const TextStyle(color: Color(0xBFF5EDE0)),
          ),
          const SizedBox(height: 14),
          if (isActive) ...[
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(999),
              backgroundColor: const Color(0x33281514),
            ),
            const SizedBox(height: 12),
          ],
          for (final item in order.items.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.quantity} x ${item.itemName}',
                      style: const TextStyle(color: Color(0xFFF5EDE0)),
                    ),
                  ),
                  Text(
                    _currency(item.lineTotal),
                    style: const TextStyle(color: Color(0xFFD8A251)),
                  ),
                ],
              ),
            ),
          if (order.items.length > 4)
            Text(
              '+${order.items.length - 4} more items',
              style: const TextStyle(color: Color(0x99F5EDE0)),
            ),
          if (order.deliveryAddress?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              'Delivery: ${order.deliveryAddress}',
              style: const TextStyle(color: Color(0xCCF5EDE0), height: 1.5),
            ),
          ],
          const Divider(height: 26, color: Color(0x1EF5EDE0)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Total ${_currency(order.total)}',
                style: const TextStyle(
                  color: Color(0xFFF9EFE5),
                  fontWeight: FontWeight.w900,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: onReceipt,
                    child: const Text('View Receipt'),
                  ),
                  if (onTrack != null)
                    OutlinedButton(
                      onPressed: onTrack,
                      child: const Text('Track Order'),
                    ),
                  FilledButton(
                    onPressed: onReorder,
                    child: const Text('Reorder'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardsSection extends StatelessWidget {
  const _RewardsSection({
    super.key,
    required this.rewards,
    required this.onRedeem,
  });

  final Map<String, dynamic> rewards;
  final ValueChanged<int> onRedeem;

  @override
  Widget build(BuildContext context) {
    final points = int.tryParse(rewards['points']?.toString() ?? '0') ?? 0;
    final next =
        int.tryParse(rewards['next_reward_points']?.toString() ?? '200') ?? 200;
    final rewardList = _mapList(rewards['rewards']);
    final history = _mapList(rewards['history']);
    final promos = _mapList(rewards['active_promos']);

    return _SectionCard(
      title: 'Loyalty / Rewards',
      subtitle: 'Earn points, redeem rewards, and keep track of promos.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SoftPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$points points',
                  style: const TextStyle(
                    color: Color(0xFFF9EFE5),
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (points / next).clamp(0, 1).toDouble(),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(next - points).clamp(0, next)} points needed for the next reward.',
                  style: const TextStyle(color: Color(0xBFF5EDE0)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Subheading('Available Rewards'),
          if (rewardList.isEmpty)
            const _EmptyState(
              icon: Icons.card_giftcard_outlined,
              title: 'No rewards yet',
              message: 'Keep ordering to unlock your next Valco reward.',
            )
          else
            for (final reward in rewardList)
              _SimpleRowCard(
                title: reward['title']?.toString() ?? 'Reward',
                subtitle: reward['description']?.toString() ?? '',
                trailing: FilledButton(
                  onPressed: reward['status'] == 'available'
                      ? () => onRedeem(_int(reward['id']))
                      : null,
                  child: Text(_formatEnum(reward['status'])),
                ),
              ),
          const SizedBox(height: 18),
          _Subheading('Active Vouchers / Promos'),
          for (final promo in promos)
            _SimpleRowCard(
              title: promo['title']?.toString() ?? 'Promo',
              subtitle: promo['description']?.toString() ?? '',
            ),
          const SizedBox(height: 18),
          _Subheading('Reward History'),
          if (history.isEmpty)
            const Text(
              'No reward history yet.',
              style: TextStyle(color: Color(0xBFF5EDE0)),
            )
          else
            for (final entry in history)
              _SimpleRowCard(
                title:
                    '${entry['points']} points · ${_formatEnum(entry['type'])}',
                subtitle: entry['description']?.toString() ?? '',
              ),
        ],
      ),
    );
  }
}

class _FavoritesSection extends StatefulWidget {
  const _FavoritesSection({
    super.key,
    required this.favorites,
    required this.menuItems,
    required this.onAdd,
    required this.onAddToCart,
    required this.onBuyNow,
    required this.onRemove,
  });

  final List<Map<String, dynamic>> favorites;
  final List<MenuPreviewItem> menuItems;
  final Future<void> Function(int menuItemId, String? notes) onAdd;
  final ValueChanged<MenuPreviewItem> onAddToCart;
  final ValueChanged<MenuPreviewItem> onBuyNow;
  final ValueChanged<int> onRemove;

  @override
  State<_FavoritesSection> createState() => _FavoritesSectionState();
}

class _FavoritesSectionState extends State<_FavoritesSection> {
  int? _menuItemId;
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Favorites / Saved Items',
      subtitle: 'Save drinks and meals for faster repeat ordering.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SoftPanel(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 280,
                  child: _labeledInput(
                    label: 'Menu Item',
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _menuItemId,
                      decoration: const InputDecoration(),
                      items: widget.menuItems
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                item.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _menuItemId = value),
                    ),
                  ),
                ),
                SizedBox(
                  width: 280,
                  child: _labeledInput(
                    label: 'Customization Notes',
                    child: TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        hintText: 'Optional notes',
                      ),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _menuItemId == null
                      ? null
                      : () => widget.onAdd(
                          _menuItemId!,
                          _notesController.text.trim().isEmpty
                              ? null
                              : _notesController.text.trim(),
                        ),
                  icon: const Icon(Icons.favorite_border_rounded),
                  label: const Text('Save Favorite'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (widget.favorites.isEmpty)
            const _EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No favorites saved',
              message: 'Choose a menu item above to save it here.',
            )
          else
            for (final favorite in widget.favorites)
              Builder(
                builder: (context) {
                  final menuItemJson = favorite['menu_item'];
                  final favoriteMenuItem = menuItemJson is Map
                      ? MenuPreviewItem.fromJson(
                          Map<String, dynamic>.from(menuItemJson),
                        )
                      : null;

                  return _SimpleRowCard(
                    title: ((menuItemJson as Map?)?['name'] ?? 'Saved item')
                        .toString(),
                    subtitle:
                        favorite['customization_notes']?.toString() ??
                        'No customizations saved.',
                    trailing: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: favoriteMenuItem == null
                              ? null
                              : () => widget.onAddToCart(favoriteMenuItem),
                          child: const Text('Add to Cart'),
                        ),
                        OutlinedButton(
                          onPressed: favoriteMenuItem == null
                              ? null
                              : () => widget.onBuyNow(favoriteMenuItem),
                          child: const Text('Buy Now'),
                        ),
                        TextButton(
                          onPressed: () =>
                              widget.onRemove(_int(favorite['id'])),
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}

class _AddressesSection extends StatelessWidget {
  const _AddressesSection({
    super.key,
    required this.addresses,
    required this.onSave,
    required this.onDelete,
    required this.onDefault,
  });

  final List<Map<String, dynamic>> addresses;
  final Future<void> Function(Map<String, dynamic> payload, int? id) onSave;
  final ValueChanged<int> onDelete;
  final ValueChanged<int> onDefault;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Saved Addresses',
      subtitle: 'Manage delivery addresses and notes.',
      action: FilledButton.icon(
        onPressed: () => _openAddressDialog(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Address'),
      ),
      child: addresses.isEmpty
          ? const _EmptyState(
              icon: Icons.location_on_outlined,
              title: 'No saved addresses',
              message: 'Add a delivery address to speed up checkout.',
            )
          : Column(
              children: [
                for (final address in addresses)
                  _SimpleRowCard(
                    title:
                        '${address['label']} ${address['is_default'] == true ? '· Default' : ''}',
                    subtitle:
                        '${address['contact_name']} · ${address['contact_phone']}\n${address['full_address']}\n${address['delivery_notes'] ?? ''}',
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () =>
                              _openAddressDialog(context, address: address),
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed: address['is_default'] == true
                              ? null
                              : () => onDefault(_int(address['id'])),
                          child: const Text('Default'),
                        ),
                        TextButton(
                          onPressed: () => onDelete(_int(address['id'])),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _openAddressDialog(
    BuildContext context, {
    Map<String, dynamic>? address,
  }) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _AddressDialog(address: address),
    );

    if (result != null) {
      await onSave(result, address == null ? null : _int(address['id']));
    }
  }
}

class _AddressDialog extends StatefulWidget {
  const _AddressDialog({this.address});

  final Map<String, dynamic>? address;

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _notes;
  late bool _isDefault;

  @override
  void initState() {
    super.initState();
    final data = widget.address ?? {};
    _label = TextEditingController(text: data['label']?.toString() ?? '');
    _name = TextEditingController(text: data['contact_name']?.toString() ?? '');
    _phone = TextEditingController(
      text: data['contact_phone']?.toString() ?? '',
    );
    _address = TextEditingController(
      text: data['full_address']?.toString() ?? '',
    );
    _notes = TextEditingController(
      text: data['delivery_notes']?.toString() ?? '',
    );
    _isDefault = data['is_default'] == true;
  }

  @override
  void dispose() {
    _label.dispose();
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dialogWidth = MediaQuery.sizeOf(context).width < 560
        ? MediaQuery.sizeOf(context).width - 48
        : 520.0;

    return AlertDialog(
      title: Text(widget.address == null ? 'Add Address' : 'Edit Address'),
      content: SizedBox(
        width: dialogWidth,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(
                  _label,
                  'Label',
                  required: true,
                  labelColor: _lightFieldLabelColor,
                ),
                _dialogField(
                  _name,
                  'Contact Name',
                  required: true,
                  labelColor: _lightFieldLabelColor,
                ),
                _dialogField(
                  _phone,
                  'Contact Phone',
                  required: true,
                  labelColor: _lightFieldLabelColor,
                ),
                _labeledInput(
                  label: 'Full Address',
                  labelColor: _lightFieldLabelColor,
                  child: ValenciaAddressAutocompleteField(
                    controller: _address,
                    labelText: '',
                    hintText: 'Street, barangay, city',
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'Required';
                      }
                      if (!isAllowedValenciaAddress(text)) {
                        return valenciaAddressError;
                      }
                      return null;
                    },
                  ),
                ),
                _dialogField(
                  _notes,
                  'Delivery Notes',
                  maxLines: 2,
                  labelColor: _lightFieldLabelColor,
                ),
                SwitchListTile(
                  value: _isDefault,
                  onChanged: (value) => setState(() => _isDefault = value),
                  title: const Text('Set as default address'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop({
              'label': _label.text.trim(),
              'contact_name': _name.text.trim(),
              'contact_phone': _phone.text.trim(),
              'full_address': _address.text.trim(),
              'delivery_notes': _notes.text.trim().isEmpty
                  ? null
                  : _notes.text.trim(),
              'is_default': _isDefault,
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  const _ReviewsSection({
    super.key,
    required this.reviewsData,
    required this.onSave,
    required this.onDelete,
  });

  final Map<String, dynamic> reviewsData;
  final Future<void> Function(
    int? id,
    int? orderId,
    int rating,
    String? comment,
  )
  onSave;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final reviews = _mapList(reviewsData['reviews']);
    final eligible = _mapList(reviewsData['eligible_orders']);

    return _SectionCard(
      title: 'Reviews and Ratings',
      subtitle: 'Reviews are limited to your completed or delivered orders.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Subheading('Eligible Finished Orders'),
          if (eligible.isEmpty)
            const _EmptyState(
              icon: Icons.rate_review_outlined,
              title: 'No orders available for review',
              message:
                  'Finished orders that you have not reviewed will appear here.',
            )
          else
            for (final order in eligible)
              _SimpleRowCard(
                title: order['order_number']?.toString() ?? 'Order',
                subtitle: 'Total ${_currency(_double(order['total']))}',
                trailing: FilledButton(
                  onPressed: () =>
                      _openReviewDialog(context, orderId: _int(order['id'])),
                  child: const Text('Review'),
                ),
              ),
          const SizedBox(height: 18),
          _Subheading('Your Reviews'),
          if (reviews.isEmpty)
            const Text(
              'No reviews submitted yet.',
              style: TextStyle(color: Color(0xBFF5EDE0)),
            )
          else
            for (final review in reviews)
              _SimpleRowCard(
                title: '${'★' * _int(review['rating'])} ${review['rating']}/5',
                subtitle:
                    '${(review['order'] as Map?)?['order_number'] ?? 'Order'}\n${review['comment'] ?? ''}',
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => _openReviewDialog(
                        context,
                        id: _int(review['id']),
                        initialRating: _int(review['rating']),
                        initialComment: review['comment']?.toString(),
                      ),
                      child: const Text('Edit'),
                    ),
                    TextButton(
                      onPressed: () => onDelete(_int(review['id'])),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _openReviewDialog(
    BuildContext context, {
    int? id,
    int? orderId,
    int initialRating = 5,
    String? initialComment,
  }) async {
    final result = await showDialog<_ReviewResult>(
      context: context,
      builder: (_) => _ReviewDialog(
        initialRating: initialRating,
        initialComment: initialComment,
      ),
    );

    if (result != null) {
      await onSave(id, orderId, result.rating, result.comment);
    }
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.initialRating, this.initialComment});

  final int initialRating;
  final String? initialComment;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late int _rating;
  late final TextEditingController _comment;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
    _comment = TextEditingController(text: widget.initialComment ?? '');
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Order Review'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: const Color(0xFFD8A251),
                  ),
                ),
            ],
          ),
          _labeledInput(
            label: 'Comment',
            labelColor: _lightFieldLabelColor,
            child: TextField(
              controller: _comment,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Write your review',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _ReviewResult(
              rating: _rating,
              comment: _comment.text.trim().isEmpty
                  ? null
                  : _comment.text.trim(),
            ),
          ),
          child: const Text('Save Review'),
        ),
      ],
    );
  }
}

class _ReviewResult {
  const _ReviewResult({required this.rating, this.comment});

  final int rating;
  final String? comment;
}

class _NotificationsSection extends StatelessWidget {
  const _NotificationsSection({
    super.key,
    required this.notifications,
    required this.onRead,
    required this.onReadAll,
    required this.onClear,
  });

  final List<Map<String, dynamic>> notifications;
  final ValueChanged<int> onRead;
  final VoidCallback onReadAll;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Notifications / Messages',
      subtitle: 'Order updates, promos, loyalty updates, and account messages.',
      action: Wrap(
        spacing: 8,
        children: [
          OutlinedButton(onPressed: onReadAll, child: const Text('Read All')),
          OutlinedButton(onPressed: onClear, child: const Text('Clear')),
        ],
      ),
      child: notifications.isEmpty
          ? const _EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications',
              message: 'Order and reward updates will appear here.',
            )
          : Column(
              children: [
                for (final notification in notifications)
                  _SimpleRowCard(
                    title: notification['title']?.toString() ?? 'Notification',
                    subtitle:
                        '${notification['message'] ?? ''}\n${_formatEnum(notification['type'])}',
                    trailing: notification['is_read'] == true
                        ? const Text('Read')
                        : TextButton(
                            onPressed: () => onRead(_int(notification['id'])),
                            child: const Text('Mark Read'),
                          ),
                  ),
              ],
            ),
    );
  }
}

class _ProfileSecuritySection extends StatefulWidget {
  const _ProfileSecuritySection({
    super.key,
    required this.user,
    required this.authController,
    required this.onProfileSaved,
    required this.onPasswordSaved,
  });

  final AuthUser user;
  final AuthController authController;
  final VoidCallback onProfileSaved;
  final Future<void> Function(String current, String next, String confirm)
  onPasswordSaved;

  @override
  State<_ProfileSecuritySection> createState() =>
      _ProfileSecuritySectionState();
}

class _ProfileSecuritySectionState extends State<_ProfileSecuritySection> {
  final _profileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _photo;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _showPasswords = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.user.name);
    _email = TextEditingController(text: widget.user.email);
    _phone = TextEditingController(text: widget.user.phone ?? '');
    _photo = TextEditingController(text: widget.user.profilePhotoUrl ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _photo.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Profile & Security',
      subtitle: 'Update customer-safe profile details and password.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Subheading('Profile Information'),
          Form(
            key: _profileKey,
            child: _SoftPanel(
              child: Column(
                children: [
                  _dialogField(_name, 'Name', required: true),
                  _dialogField(_email, 'Email', required: true, email: true),
                  _dialogField(_phone, 'Phone'),
                  _dialogField(_photo, 'Profile Photo URL'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: widget.authController.isBusy
                          ? null
                          : () async {
                              if (!_profileKey.currentState!.validate()) return;
                              final saved = await widget.authController
                                  .updateProfile(
                                    name: _name.text.trim(),
                                    email: _email.text.trim(),
                                    phone: _phone.text.trim().isEmpty
                                        ? null
                                        : _phone.text.trim(),
                                    profilePhotoUrl: _photo.text.trim().isEmpty
                                        ? null
                                        : _photo.text.trim(),
                                  );
                              if (saved) widget.onProfileSaved();
                            },
                      child: Text(
                        widget.authController.isBusy
                            ? 'Saving...'
                            : 'Save Profile',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _Subheading('Change Password / Security'),
          Form(
            key: _passwordKey,
            child: _SoftPanel(
              child: Column(
                children: [
                  _labeledInput(
                    label: 'Current Password',
                    child: TextFormField(
                      controller: _currentPassword,
                      obscureText: !_showPasswords,
                      decoration: const InputDecoration(),
                      validator: (value) =>
                          value == null || value.isEmpty ? 'Required.' : null,
                    ),
                  ),
                  _labeledInput(
                    label: 'New Password',
                    child: TextFormField(
                      controller: _newPassword,
                      obscureText: !_showPasswords,
                      decoration: const InputDecoration(),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required.';
                        if (value.length < 8) return 'Minimum 8 characters.';
                        return null;
                      },
                    ),
                  ),
                  _labeledInput(
                    label: 'Confirm New Password',
                    child: TextFormField(
                      controller: _confirmPassword,
                      obscureText: !_showPasswords,
                      decoration: const InputDecoration(),
                      validator: (value) => value != _newPassword.text
                          ? 'Passwords do not match.'
                          : null,
                    ),
                  ),
                  SwitchListTile(
                    value: _showPasswords,
                    onChanged: (value) =>
                        setState(() => _showPasswords = value),
                    title: const Text('Show passwords'),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        if (!_passwordKey.currentState!.validate()) return;
                        await widget.onPasswordSaved(
                          _currentPassword.text,
                          _newPassword.text,
                          _confirmPassword.text,
                        );
                        _currentPassword.clear();
                        _newPassword.clear();
                        _confirmPassword.clear();
                      },
                      child: const Text('Save Password'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatefulWidget {
  const _SettingsSection({
    super.key,
    required this.preferences,
    required this.onSave,
  });

  final Map<String, dynamic> preferences;
  final Future<void> Function(Map<String, dynamic> payload) onSave;

  @override
  State<_SettingsSection> createState() => _SettingsSectionState();
}

class _SettingsSectionState extends State<_SettingsSection> {
  late String _contact;
  late bool _marketing;
  late String _fulfillment;
  late String _payment;
  late final TextEditingController _paymentLabel;
  late String _language;

  @override
  void initState() {
    super.initState();
    _contact =
        widget.preferences['preferred_contact_method']?.toString() ?? 'email';
    _marketing = _boolValue(
      widget.preferences['marketing_opt_in'],
      fallback: true,
    );
    _fulfillment =
        widget.preferences['preferred_fulfillment_type']?.toString() ??
        'pickup';
    _payment = _normalizePaymentMethod(
      widget.preferences['preferred_payment_method']?.toString(),
    );
    _paymentLabel = TextEditingController(
      text: widget.preferences['payment_label']?.toString() ?? '',
    );
    _language = widget.preferences['language']?.toString() ?? 'en';
  }

  @override
  void dispose() {
    _paymentLabel.dispose();
    super.dispose();
  }

  bool _boolValue(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;

    final text = value.toString().trim().toLowerCase();
    if (text.isEmpty) return fallback;
    if (text == 'true' || text == '1' || text == 'yes') return true;
    if (text == 'false' || text == '0' || text == 'no') return false;

    return fallback;
  }

  String _normalizePaymentMethod(String? value) {
    switch (value) {
      case 'cash':
      case 'e_wallet':
        return value!;
      case 'card':
      default:
        return 'e_wallet';
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Settings / Preferences',
      subtitle:
          'Tune contact, marketing, fulfillment, and payment preferences.',
      child: _SoftPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dropdown('Preferred Contact', _contact, [
              'email',
              'sms',
              'phone',
            ], (v) => setState(() => _contact = v)),
            _dropdown(
              'Preferred Fulfillment',
              _fulfillment,
              ['dine_in', 'pickup', 'delivery'],
              (v) => setState(() => _fulfillment = v),
            ),
            _dropdown('Preferred Payment', _payment, [
              'cash',
              'e_wallet',
            ], (v) => setState(() => _payment = v)),
            _settingsField(
              label: 'Payment Preference Label',
              child: TextField(
                controller: _paymentLabel,
                decoration: const InputDecoration(
                  hintText: 'Cash or PayMongo E-wallet',
                  helperText:
                      'Label only. Use this to name Cash or PayMongo E-wallet.',
                ),
              ),
            ),
            _dropdown('Language', _language, [
              'en',
              'fil',
            ], (v) => setState(() => _language = v)),
            SwitchListTile(
              value: _marketing,
              onChanged: (value) => setState(() => _marketing = value),
              title: const Text('Receive promos and marketing updates'),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => widget.onSave({
                  'preferred_contact_method': _contact,
                  'marketing_opt_in': _marketing,
                  'preferred_fulfillment_type': _fulfillment,
                  'preferred_payment_method': _payment,
                  'payment_label': _paymentLabel.text.trim().isEmpty
                      ? null
                      : _paymentLabel.text.trim(),
                  'language': _language,
                  'theme': 'light',
                }),
                child: const Text('Save Preferences'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) {
    return _settingsField(
      label: label,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: value,
        decoration: const InputDecoration(),
        items: options
            .map(
              (option) => DropdownMenuItem(
                value: option,
                child: Text(_formatEnum(option)),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      ),
    );
  }

  Widget _settingsField({required String label, required Widget child}) {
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
}

class _AccountActionsSection extends StatelessWidget {
  const _AccountActionsSection({
    super.key,
    required this.isBusy,
    required this.onLogout,
    required this.onRequest,
  });

  final bool isBusy;
  final Future<void> Function() onLogout;
  final Future<void> Function(String type, String? reason) onRequest;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Logout / Account Actions',
      subtitle: 'Sign out or submit account requests.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SoftPanel(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: isBusy ? null : onLogout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
                OutlinedButton(
                  onPressed: () => onRequest('deactivate_request', null),
                  child: const Text('Request Deactivation'),
                ),
                OutlinedButton(
                  onPressed: () => onRequest('delete_request', null),
                  child: const Text('Request Account Deletion'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Deletion and deactivation requests are reviewed so order, receipt, and payment records remain safe for business reporting.',
            style: TextStyle(color: Color(0xBFF5EDE0), height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF130B08),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x20F5EDE0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 40,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 640;

              return Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: compact ? constraints.maxWidth : 520,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: const Color(0xFFF8EFE4),
                            fontSize: compact ? 24 : 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: Color(0xBFF5EDE0),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (action case final Widget actionWidget) actionWidget,
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }
}

class _SoftPanel extends StatelessWidget {
  const _SoftPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B100C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x20F5EDE0)),
      ),
      child: child,
    );
  }
}

class _SimpleRowCard extends StatelessWidget {
  const _SimpleRowCard({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return _SoftPanel(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;

          return Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: compact ? constraints.maxWidth : 480,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFFF8EFE4),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xBFF5EDE0),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing case final Widget trailingWidget) trailingWidget,
            ],
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF1B100C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x20F5EDE0)),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFD8A251), size: 38),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFF8EFE4),
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xBFF5EDE0), height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x26D8A251),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x55D8A251)),
      ),
      child: Text(
        _formatEnum(status),
        style: const TextStyle(
          color: Color(0xFFFFD99A),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Subheading extends StatelessWidget {
  const _Subheading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFF8EFE4),
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError ? const Color(0x332D0C08) : const Color(0x26306018),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isError ? const Color(0x66E08B80) : const Color(0x668CC96F),
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? const Color(0xFFFFB4A8) : const Color(0xFFCFF2B8),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AccountFailure extends StatelessWidget {
  const _AccountFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _SectionCard(
        title: 'Account could not load',
        subtitle: message,
        action: FilledButton(onPressed: onRetry, child: const Text('Retry')),
        child: const SizedBox.shrink(),
      ),
    );
  }
}

const _darkFieldLabelColor = Color(0xFFF5EDE0);
const _lightFieldLabelColor = Color(0xFF3A2618);

Widget _labeledInput({
  required String label,
  required Widget child,
  Color labelColor = _darkFieldLabelColor,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: labelColor, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

Widget _dialogField(
  TextEditingController controller,
  String label, {
  bool required = false,
  bool email = false,
  int maxLines = 1,
  Color labelColor = _darkFieldLabelColor,
}) {
  return _labeledInput(
    label: label,
    labelColor: labelColor,
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: const InputDecoration(),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return '$label is required.';
        if (email && !text.contains('@')) return 'Enter a valid email.';
        return null;
      },
    ),
  );
}

int _int(dynamic value) => int.tryParse(value?.toString() ?? '0') ?? 0;

double _double(dynamic value) => double.tryParse(value?.toString() ?? '0') ?? 0;

List<Map<String, dynamic>> _mapList(dynamic value) {
  if (value is List) {
    return value.whereType<Map<String, dynamic>>().toList();
  }
  return const [];
}

int _primarySectionIndex(_AccountSection section) {
  final index = _primaryAccountSections.indexOf(section);
  return index < 0 ? 0 : index;
}

bool _isPastCustomerOrder(AdminOrder order) {
  return switch (order.status) {
    'completed' || 'cancelled' || 'delivered' => true,
    _ => false,
  };
}

String _formatEnum(dynamic value) {
  final text = value?.toString() ?? '';
  if (text.isEmpty) return '';
  return text
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _formatDateTime(DateTime? date) {
  if (date == null) return 'Not available';
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.month}/${date.day}/${date.year} $hour:$minute';
}

String _currency(double value) => 'P ${value.toStringAsFixed(2)}';

double _statusProgress(String status) {
  return switch (status) {
    'pending' => 0.10,
    'paid' => 0.25,
    'preparing' => 0.50,
    'ready' => 0.75,
    'out_for_delivery' => 0.85,
    'delivered' => 1.0,
    'completed' => 1.0,
    'cancelled' => 0.0,
    _ => 0.0,
  };
}
