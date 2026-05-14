import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/menu_preview_item.dart';
import '../state/cart_controller.dart';
import '../models/our_story_content.dart';
import '../services/api_service.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_video_background.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'cashier_shell_screen.dart';
import 'login_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.apiService,
    required this.authController,
  });

  static const routeName = '/';

  final ApiService apiService;
  final AuthController authController;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

enum _HomeSection { bestSellers, about, ordering, footer }

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _defaultOurStoryContent = OurStoryContent(
    label: 'ABOUT VALCO CAFE',
    title: 'A calm place for coffee and conversation.',
    descriptionParagraph1:
        'Valco Cafe is designed to feel warm, composed, and easy to settle into. The space, food, and coffee are presented with care, without trying to feel overstated.',
    descriptionParagraph2:
        'This section keeps the story simple: a dark coffeehouse setting, a grounded visual identity, and a comfortable atmosphere for everyday visits. The goal is to present the brand clearly and honestly, with room for the space itself to speak.',
    imageAltText: 'Valco Cafe story image',
    usesDefaultImage: true,
  );
  static const _orderingSteps = [
    (
      step: '01',
      title: 'Choose your favorites',
      description:
          'Browse best sellers, meals, and signature drinks curated for quick discovery.',
      icon: Icons.menu_book_outlined,
    ),
    (
      step: '02',
      title: 'Pick your ordering style',
      description:
          'Go for dine-in, pickup, or kiosk ordering based on how you want to enjoy Valco.',
      icon: Icons.point_of_sale_outlined,
    ),
    (
      step: '03',
      title: 'Settle in or take it with you',
      description:
          'Enjoy handcrafted service, warm ambience, and a smooth premium experience.',
      icon: Icons.celebration_outlined,
    ),
  ];

  late Future<List<MenuPreviewItem>> _menuFuture;
  Future<OurStoryContent>? _ourStoryFuture;
  StreamSubscription<void>? _ourStoryUpdatesSubscription;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _bestSellersKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _orderingKey = GlobalKey();
  final GlobalKey _footerKey = GlobalKey();

  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _menuFuture = widget.apiService.fetchMenuPreview();
    _ourStoryFuture = widget.apiService.fetchOurStoryContent();
    _scrollController.addListener(_handleScroll);
    _ourStoryUpdatesSubscription = ApiService.ourStoryUpdates.stream.listen((
      _,
    ) {
      if (!mounted) return;
      setState(() {
        _ourStoryFuture = widget.apiService.fetchOurStoryContent();
      });
    });
  }

  @override
  void dispose() {
    _ourStoryUpdatesSubscription?.cancel();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    final next = _scrollController.offset > 24;
    if (next != _scrolled) {
      setState(() {
        _scrolled = next;
      });
    }
  }

  void _openAccountOrLogin(BuildContext context) {
    Navigator.of(context).pushNamed(
      widget.authController.isAuthenticated
          ? widget.authController.isCashier
                ? CashierShellScreen.routeName
                : AccountScreen.routeName
          : LoginScreen.routeName,
    );
  }

  Future<OurStoryContent> _getOurStoryFuture() {
    return _ourStoryFuture ??= widget.apiService.fetchOurStoryContent();
  }

  Future<void> _scrollToSection(_HomeSection section) async {
    final key = switch (section) {
      _HomeSection.bestSellers => _bestSellersKey,
      _HomeSection.about => _aboutKey,
      _HomeSection.ordering => _orderingKey,
      _HomeSection.footer => _footerKey,
    };

    final context = key.currentContext;
    if (context == null) return;

    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  double _scrollContentTopInset(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width < 380) {
      return 92;
    }
    if (width < 760) {
      return 88;
    }
    if (width < 980) {
      return 72;
    }
    return 24;
  }

  void _openCart() {
    Navigator.of(context).pushNamed(CartScreen.routeName);
  }

  void _addToCart(MenuPreviewItem item) {
    ref.read(cartProvider.notifier).addItem(item);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Added to cart')));
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.authController.user?.name;
    final isMobile = MediaQuery.sizeOf(context).width < 760;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _HomepageBackdrop()),
          SafeArea(
            top: false,
            bottom: false,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(height: _scrollContentTopInset(context)),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _HeroSection(
                        isAuthenticated: widget.authController.isAuthenticated,
                        userName: userName,
                        onPrimaryAction: () => _openAccountOrLogin(context),
                        onBrowseMenu: () =>
                            _scrollToSection(_HomeSection.bestSellers),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                        child: Column(
                          children: [
                            _SectionWrap(
                              key: _bestSellersKey,
                              child: _BestSellersSection(
                                menuFuture: _menuFuture,
                                onPrimaryAction: () =>
                                    _openAccountOrLogin(context),
                                onAddToCart: _addToCart,
                              ),
                            ),
                            const SizedBox(height: 24),
                            _SectionWrap(
                              key: _aboutKey,
                              child: FutureBuilder<OurStoryContent>(
                                future: _getOurStoryFuture(),
                                builder: (context, snapshot) {
                                  return _AboutSection(
                                    content:
                                        snapshot.data ??
                                        _defaultOurStoryContent,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 24),
                            _SectionWrap(
                              key: _orderingKey,
                              child: _HowOrderingWorksSection(
                                onPrimaryAction: () =>
                                    _openAccountOrLogin(context),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _ClosingCtaSection(
                              onPrimaryAction: () =>
                                  _openAccountOrLogin(context),
                              onSecondaryAction: () =>
                                  _scrollToSection(_HomeSection.footer),
                            ),
                            const SizedBox(height: 28),
                            _FooterSection(key: _footerKey),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: EdgeInsets.fromLTRB(
                  isMobile ? 14 : 18,
                  isMobile ? 8 : 10,
                  isMobile ? 14 : 18,
                  0,
                ),
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 14 : 18,
                  isMobile ? 12 : 16,
                  isMobile ? 14 : 18,
                  isMobile ? 12 : 16,
                ),
                decoration: BoxDecoration(
                  color: _scrolled
                      ? const Color(0xEC120A07)
                      : const Color(0xC4120A07),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x22F5EDE0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x52000000),
                      blurRadius: 24,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: _TopNav(
                  userName: userName,
                  isAuthenticated: widget.authController.isAuthenticated,
                  onPrimaryAction: () => _openAccountOrLogin(context),
                  onNavigate: _scrollToSection,
                  onOpenCart: _openCart,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomepageBackdrop extends StatelessWidget {
  const _HomepageBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0705), Color(0xFF130B08), Color(0xFF090604)],
        ),
      ),
      child: Stack(
        children: const [
          Positioned(
            top: -140,
            left: -90,
            child: _Glow(size: 460, color: Color(0x2EC78848)),
          ),
          Positioned(
            top: 220,
            right: -120,
            child: _Glow(size: 360, color: Color(0x18D4A04A)),
          ),
          Positioned(
            bottom: 240,
            left: -100,
            child: _Glow(size: 340, color: Color(0x17402618)),
          ),
          Positioned(
            bottom: -100,
            right: -50,
            child: _Glow(size: 300, color: Color(0x12D4A04A)),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}

class _TopNav extends StatelessWidget {
  const _TopNav({
    required this.userName,
    required this.isAuthenticated,
    required this.onPrimaryAction,
    required this.onNavigate,
    required this.onOpenCart,
  });

  final String? userName;
  final bool isAuthenticated;
  final VoidCallback onPrimaryAction;
  final Future<void> Function(_HomeSection section) onNavigate;
  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1080;
        final isCompact = width < 760;

        final navItems = [
          ('Menu', _HomeSection.bestSellers),
          ('Order', _HomeSection.ordering),
          ('Our Story', _HomeSection.about),
        ];

        if (isCompact) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(child: _BrandLogo(compact: true)),
              const SizedBox(width: 10),
              _NavActionButton(
                label: isAuthenticated ? (userName ?? 'Account') : 'Sign In',
                filled: false,
                onPressed: onPrimaryAction,
                compact: true,
              ),
              const SizedBox(width: 8),
              _CartBadgeButton(compact: true, onPressed: onOpenCart),
              const SizedBox(width: 8),
              _NavMenuButton(items: navItems, onSelected: onNavigate),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(flex: 3, child: _BrandLogo()),
            if (isDesktop)
              Expanded(
                flex: 5,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x081F140E),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x10F5EDE0)),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 20,
                      runSpacing: 6,
                      children: [
                        ...navItems.map(
                          (item) => _NavLink(
                            label: item.$1,
                            onTap: () => onNavigate(item.$2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ...navItems.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _NavChip(
                            label: item.$1,
                            onTap: () => onNavigate(item.$2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(width: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _NavActionButton(
                  label: isAuthenticated ? (userName ?? 'Account') : 'Sign In',
                  filled: false,
                  onPressed: onPrimaryAction,
                ),
                _NavActionButton(
                  label: 'Order Now',
                  filled: true,
                  onPressed: onPrimaryAction,
                ),
                _CartBadgeButton(onPressed: onOpenCart),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({this.compact = false});

  final bool compact;
  static const String _brandPrimary = '𝑽𝒂𝒍𝒄𝒐 ';
  static const String _brandAccent = '𝑪𝒂𝒇𝒆';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              color: Color(0xFFF8F1E7),
              fontSize: compact ? 24 : 30,
              height: 0.95,
              fontWeight: FontWeight.w400,
              fontFamily: 'Georgia',
              letterSpacing: 0.3,
            ),
            children: const [
              TextSpan(text: _brandPrimary),
              TextSpan(
                text: _brandAccent,
                style: TextStyle(
                  color: Color(0xFFD4A04A),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: 6),
          const Text(
            'PREMIUM COFFEEHOUSE EXPERIENCE',
            style: TextStyle(
              color: Color(0x99F5EDE0),
              fontSize: 10.5,
              letterSpacing: 3.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xEAF5EDE0),
            fontSize: 10.8,
            letterSpacing: 3.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _NavChip extends StatelessWidget {
  const _NavChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x121F140E),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x18F5EDE0)),
        ),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xCCF5EDE0),
            fontSize: 10.5,
            letterSpacing: 2.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _NavActionButton extends StatelessWidget {
  const _NavActionButton({
    required this.label,
    required this.filled,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isOrderCta = filled && label.trim().toLowerCase() == 'order now';
    final backgroundColor = filled ? AppTheme.gold : Colors.transparent;
    final borderColor = filled
        ? AppTheme.goldLight
        : AppTheme.goldOutline.withValues(alpha: 0.72);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onPressed,
      child: Container(
        height: compact ? 40 : (isOrderCta ? 52 : 50),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : (isOrderCta ? 24 : 22),
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: backgroundColor,
          border: Border.all(color: borderColor, width: filled ? 1.1 : 1),
          gradient: filled
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.goldDeep,
                    AppTheme.gold,
                    AppTheme.goldLight,
                  ],
                  stops: [0.0, 0.58, 1.0],
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: filled
                  ? (isOrderCta
                        ? AppTheme.gold.withValues(alpha: 0.6)
                        : AppTheme.gold.withValues(alpha: 0.38))
                  : AppTheme.gold.withValues(alpha: 0.08),
              blurRadius: filled ? (isOrderCta ? 30 : 18) : 8,
              offset: Offset(0, filled ? (isOrderCta ? 10 : 7) : 8),
            ),
          ],
        ),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            color: filled ? AppTheme.goldInk : AppTheme.goldLight,
            fontSize: compact ? 10.1 : (isOrderCta ? 11.6 : 11.2),
            letterSpacing: compact ? 2.1 : (isOrderCta ? 3.1 : 2.8),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NavMenuButton extends StatelessWidget {
  const _NavMenuButton({required this.items, required this.onSelected});

  final List<(String, _HomeSection)> items;
  final Future<void> Function(_HomeSection section) onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_HomeSection>(
      tooltip: 'Navigation',
      color: const Color(0xF0140D09),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0x22F5EDE0)),
      ),
      onSelected: (section) => onSelected(section),
      itemBuilder: (context) => items
          .map(
            (item) => PopupMenuItem<_HomeSection>(
              value: item.$2,
              child: Text(
                item.$1,
                style: const TextStyle(
                  color: Color(0xFFF5EDE0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0x120B0806),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x26F5EDE0)),
        ),
        child: const Icon(
          Icons.menu_rounded,
          color: Color(0xFFF5EDE0),
          size: 20,
        ),
      ),
    );
  }
}

class _CartBadgeButton extends ConsumerWidget {
  const _CartBadgeButton({required this.onPressed, this.compact = false});

  final VoidCallback onPressed;
  final bool compact;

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
            backgroundColor: const Color(0x120B0806),
            foregroundColor: const Color(0xFFF5EDE0),
            side: const BorderSide(color: Color(0x26F5EDE0)),
            minimumSize: Size(compact ? 40 : 46, compact ? 40 : 46),
          ),
          icon: Icon(
            compact
                ? Icons.shopping_cart_outlined
                : Icons.shopping_cart_rounded,
          ),
        ),
        if (count > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.gold,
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

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.isAuthenticated,
    required this.userName,
    required this.onPrimaryAction,
    required this.onBrowseMenu,
  });

  final bool isAuthenticated;
  final String? userName;
  final VoidCallback onPrimaryAction;
  final VoidCallback onBrowseMenu;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final wide = size.width >= 1080;
    final isMobile = size.width < 760;
    final horizontalPadding = isMobile
        ? 18.0
        : size.width >= 1320
        ? 52.0
        : size.width >= 900
        ? 32.0
        : 20.0;

    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: isMobile ? size.height + 56 : size.height,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: buildHeroVideoBackground(src: 'videos/valcorecord.mp4'),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x680A0604),
                      Color(0x460A0604),
                      Color(0x760A0604),
                      Color(0xA80A0604),
                    ],
                    stops: [0.0, 0.22, 0.6, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: wide
                        ? const [
                            Color(0x620A0604),
                            Color(0x180A0604),
                            Color(0x620A0604),
                          ]
                        : const [
                            Color(0x740A0604),
                            Color(0x240A0604),
                            Color(0x740A0604),
                          ],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.82, -0.15),
                      radius: 0.95,
                      colors: [Color(0x18D4A04A), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                isMobile ? 148 : 122,
                horizontalPadding,
                isMobile ? 88 : 100,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isMobile ? 318 : 1040),
                  child: _HeroCopy(
                    isAuthenticated: isAuthenticated,
                    userName: userName,
                    onPrimaryAction: onPrimaryAction,
                    onBrowseMenu: onBrowseMenu,
                    alignCenter: true,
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

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.isAuthenticated,
    required this.userName,
    required this.onPrimaryAction,
    required this.onBrowseMenu,
    required this.alignCenter,
  });

  final bool isAuthenticated;
  final String? userName;
  final VoidCallback onPrimaryAction;
  final VoidCallback onBrowseMenu;
  final bool alignCenter;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;

    final titleSize = width >= 1500
        ? 88.0
        : width >= 1180
        ? 76.0
        : width >= 900
        ? 64.0
        : width >= 700
        ? 50.0
        : width >= 420
        ? 30.0
        : 26.0;

    return Column(
      crossAxisAlignment: alignCenter
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 14 : 16,
            vertical: isMobile ? 9 : 10,
          ),
          decoration: BoxDecoration(
            color: const Color(0x1AF5EDE0),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x22F5EDE0)),
          ),
          child: Text(
            'EST. 2025 \u2022 VALENCIA CITY',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xE6F5EDE0),
              fontSize: isMobile ? 10 : 10.5,
              letterSpacing: isMobile ? 3.2 : 4.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: isMobile ? 16 : 22),
        RichText(
          textAlign: alignCenter ? TextAlign.center : TextAlign.left,
          text: TextSpan(
            style: TextStyle(
              color: const Color(0xFFF7EFE3),
              fontSize: titleSize,
              height: isMobile ? 1.02 : 0.91,
              fontWeight: FontWeight.w400,
              fontFamily: 'Lucida Bright',
              letterSpacing: 0.2,
              fontStyle: FontStyle.italic,
              shadows: const [
                Shadow(
                  color: Color(0x78000000),
                  blurRadius: 18,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            children: const [
              TextSpan(text: 'Where every sip  \n'),
              TextSpan(
                text: 'tells a story',
                style: TextStyle(
                  color: Color(0xFFD4A04A),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: isMobile ? 14 : 18),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isMobile ? 294 : 720),
          child: Text(
            isAuthenticated
                ? 'Welcome back${userName != null ? ', $userName' : ''}. Discover real Valco Cafe menu offerings and a warm cinematic coffeehouse experience designed for elegant everyday visits.'
                : 'Cinematic coffee moments, artisan comfort food, and warm hospitality in the heart of the city.',
            textAlign: alignCenter ? TextAlign.center : TextAlign.left,
            style: TextStyle(
              color: const Color(0xD6F5EDE0),
              fontSize: isMobile ? 14.2 : 15,
              height: isMobile ? 1.7 : 1.75,
            ),
          ),
        ),
        SizedBox(height: isMobile ? 20 : 28),
        isMobile
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: _ValcoButton(
                        label: 'Order Now',
                        filled: true,
                        onPressed: onPrimaryAction,
                        compact: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: _ValcoButton(
                        label: 'Explore Menu',
                        filled: false,
                        onPressed: onBrowseMenu,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              )
            : Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: alignCenter
                    ? WrapAlignment.center
                    : WrapAlignment.start,
                children: [
                  _ValcoButton(
                    label: 'Order Now',
                    filled: true,
                    onPressed: onPrimaryAction,
                  ),
                  _ValcoButton(
                    label: 'Explore Menu',
                    filled: false,
                    onPressed: onBrowseMenu,
                  ),
                ],
              ),
      ],
    );
  }
}

class _ValcoButton extends StatelessWidget {
  const _ValcoButton({
    required this.label,
    required this.filled,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = filled ? AppTheme.gold : Colors.transparent;
    final borderColor = filled
        ? AppTheme.goldLight
        : AppTheme.goldOutline.withValues(alpha: 0.72);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 22 : (filled ? 32 : 24),
          vertical: compact ? 14 : (filled ? 18 : 16),
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: backgroundColor,
          border: Border.all(color: borderColor, width: filled ? 1.1 : 1),
          gradient: filled
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.goldDeep,
                    AppTheme.gold,
                    AppTheme.goldLight,
                  ],
                  stops: [0.0, 0.58, 1.0],
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: filled
                  ? AppTheme.gold.withValues(alpha: 0.55)
                  : AppTheme.gold.withValues(alpha: 0.1),
              blurRadius: filled ? 24 : 8,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            color: filled ? AppTheme.goldInk : AppTheme.goldLight,
            fontSize: compact ? 10.8 : 11.5,
            letterSpacing: compact ? 2.2 : (filled ? 2.8 : 2.45),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SectionWrap extends StatelessWidget {
  const _SectionWrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 28),
      decoration: BoxDecoration(
        color: const Color(0xCC120B07),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x18F5EDE0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30000000),
            blurRadius: 18,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    this.title,
    this.accent,
    this.headline,
    required this.description,
  }) : assert(
         headline != null || (title != null && accent != null),
         'Provide either headline or both title and accent.',
       );

  final String label;
  final String? title;
  final String? accent;
  final String? headline;
  final String description;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final headlineSize = width >= 1200
        ? 50.0
        : width >= 760
        ? 42.0
        : 34.0;
    const textAlign = TextAlign.left;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          textAlign: textAlign,
          style: const TextStyle(
            color: Color(0xFFD4A04A),
            fontSize: 11,
            letterSpacing: 3.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        headline != null
            ? Text(
                headline!,
                textAlign: textAlign,
                style: TextStyle(
                  color: const Color(0xFFF5EDE0),
                  fontSize: headlineSize,
                  height: 0.98,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Georgia',
                  letterSpacing: 0.2,
                ),
              )
            : RichText(
                textAlign: textAlign,
                text: TextSpan(
                  style: TextStyle(
                    color: const Color(0xFFF5EDE0),
                    fontSize: headlineSize,
                    height: 0.98,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Georgia',
                    letterSpacing: 0.2,
                  ),
                  children: [
                    TextSpan(text: title),
                    TextSpan(
                      text: accent,
                      style: const TextStyle(
                        color: Color(0xFFD4A04A),
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Text(
            description,
            textAlign: textAlign,
            style: const TextStyle(
              color: Color(0xC9F5EDE0),
              fontSize: 15.5,
              height: 1.8,
            ),
          ),
        ),
      ],
    );
  }
}

class _BestSellersSection extends StatelessWidget {
  const _BestSellersSection({
    required this.menuFuture,
    required this.onPrimaryAction,
    required this.onAddToCart,
  });

  final Future<List<MenuPreviewItem>> menuFuture;
  final VoidCallback onPrimaryAction;
  final ValueChanged<MenuPreviewItem> onAddToCart;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;
    final columns = width >= 1360
        ? 4
        : width >= 1040
        ? 3
        : width >= 720
        ? 2
        : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          label: 'Featured Menu',
          title: 'Now serving',
          accent: ' at Valco.',
          description:
              'Every card here comes from your live available menu, arranged in a compact showcase that keeps each item photo bold and appetizing.',
        ),
        const SizedBox(height: 26),
        FutureBuilder<List<MenuPreviewItem>>(
          future: menuFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _MenuSkeletonGrid();
            }

            if (snapshot.hasError) {
              return const _SectionFallback(
                message: 'Best sellers are unavailable right now.',
              );
            }

            final items = snapshot.data ?? const <MenuPreviewItem>[];
            if (items.isEmpty) {
              return const _SectionFallback(
                message: 'Best sellers are unavailable right now.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x99110906),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x16F5EDE0)),
                  ),
                  child: Text(
                    '${items.length} menu item${items.length == 1 ? '' : 's'} available right now',
                    style: const TextStyle(
                      color: Color(0xFFD4A04A),
                      fontSize: 12.5,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (isMobile)
                  SizedBox(
                    height: 408,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(right: 2),
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return SizedBox(
                          width: 274,
                          child: _BestSellerCard(
                            item: item,
                            onAddToCart: () => onAddToCart(item),
                            compact: true,
                          ),
                        );
                      },
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: columns == 1 ? 1.38 : 0.98,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) => _BestSellerCard(
                      item: items[index],
                      onAddToCart: () => onAddToCart(items[index]),
                    ),
                  ),
                _SectionActionRow(onPrimaryAction: onPrimaryAction),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SectionActionRow extends StatelessWidget {
  const _SectionActionRow({required this.onPrimaryAction});

  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Crafted for dine-in moments, quick pickups, and premium everyday coffee rituals.',
            style: TextStyle(color: Color(0xB3F5EDE0), height: 1.7),
          ),
          _ValcoButton(
            label: 'Open Ordering',
            filled: true,
            onPressed: onPrimaryAction,
          ),
        ],
      ),
    );
  }
}

class _BestSellerCard extends StatelessWidget {
  const _BestSellerCard({
    required this.item,
    required this.onAddToCart,
    this.compact = false,
  });

  final MenuPreviewItem item;
  final VoidCallback onAddToCart;
  final bool compact;

  String _formatPrice(double value) => 'P ${value.toStringAsFixed(2)}';

  void _showDetails(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final screenSize = MediaQuery.of(context).size;
        final dialogWidth = screenSize.width < 640
            ? screenSize.width - 32
            : 560.0;
        final dialogMaxHeight = screenSize.height * 0.82;
        final imageHeight = (screenSize.height * 0.28).clamp(150.0, 220.0);

        return Dialog(
          backgroundColor: const Color(0xFF140C09),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0x1AF5EDE0)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: dialogWidth,
              maxHeight: dialogMaxHeight,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: imageHeight,
                      width: double.infinity,
                      child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                          ? Image.network(
                              item.imageUrl!,
                              fit: BoxFit.cover,
                              webHtmlElementStrategy:
                                  WebHtmlElementStrategy.prefer,
                              errorBuilder: (context, error, stackTrace) =>
                                  _MenuFallback(item: item),
                            )
                          : _MenuFallback(item: item),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0E0906),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0x22F5EDE0),
                              ),
                            ),
                            child: Text(
                              (item.categoryName ?? 'Menu Item').toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFFD4A04A),
                                fontSize: 10.5,
                                letterSpacing: 2.1,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.name,
                            style: const TextStyle(
                              color: Color(0xFFF7EFE3),
                              fontSize: 28,
                              height: 1.08,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatPrice(item.price),
                            style: const TextStyle(
                              color: Color(0xFFD4A04A),
                              fontSize: 17,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.description?.trim().isNotEmpty == true
                                ? item.description!.trim()
                                : 'No description available for this menu item yet.',
                            style: const TextStyle(
                              color: Color(0xD8F5EDE0),
                              height: 1.6,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _ValcoButton(
                                label: 'Add to Cart',
                                filled: true,
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  onAddToCart();
                                },
                              ),
                              _ValcoButton(
                                label: 'Close',
                                filled: false,
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryLabel = (item.categoryName ?? 'Menu Item').toUpperCase();
    final availabilityLabel = item.isAvailable ? 'Available' : 'Unavailable';
    final compactPadding = compact ? 14.0 : 18.0;
    final titleFontSize = compact ? 21.0 : 24.0;
    final priceFontSize = compact ? 15.5 : 17.0;
    final descriptionFontSize = compact ? 13.2 : 14.0;
    final descriptionMaxLines = compact ? 2 : 3;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showDetails(context),
        borderRadius: BorderRadius.circular(28),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0x20F5EDE0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x24000000),
                blurRadius: 22,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                Image.network(
                  item.imageUrl!,
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                  errorBuilder: (context, error, stackTrace) =>
                      _MenuFallback(item: item),
                )
              else
                _MenuFallback(item: item),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      Color(0xF4100906),
                      Color(0xB3120A07),
                      Color(0x22120A07),
                    ],
                    stops: [0.0, 0.52, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: compact ? compactPadding : 18,
                right: compact ? compactPadding : 18,
                top: compact ? compactPadding : 18,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 10 : 12,
                          vertical: compact ? 7 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0E0906),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0x22F5EDE0)),
                        ),
                        child: Text(
                          categoryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFFD4A04A),
                            fontSize: compact ? 9.7 : 10.5,
                            letterSpacing: compact ? 1.8 : 2.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: compact ? 34 : 38,
                      height: compact ? 34 : 38,
                      padding: const EdgeInsets.all(0),
                      decoration: BoxDecoration(
                        color: const Color(0xCC1A120D),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0x36D4A04A)),
                      ),
                      child: const Icon(
                        Icons.open_in_full_rounded,
                        color: Color(0xFFF6E0BA),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: compact ? 34 : 40,
                      height: compact ? 34 : 40,
                      decoration: BoxDecoration(
                        color: const Color(0x1FD4A04A),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0x36D4A04A)),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onAddToCart,
                          child: const Center(
                            child: Icon(
                              Icons.add_shopping_cart_rounded,
                              color: Color(0xFFF6E0BA),
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: compact ? compactPadding : 18,
                right: compact ? compactPadding : 18,
                bottom: compact ? compactPadding : 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFF7EFE3),
                        fontSize: titleFontSize,
                        height: 1.04,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatPrice(item.price),
                          style: TextStyle(
                            color: Color(0xFFD4A04A),
                            fontSize: priceFontSize,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: item.isAvailable
                                ? const Color(0x1FD4A04A)
                                : const Color(0x332A201B),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: item.isAvailable
                                  ? const Color(0x36D4A04A)
                                  : const Color(0x4C8F6B48),
                            ),
                          ),
                          child: Text(
                            availabilityLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: item.isAvailable
                                  ? const Color(0xFFF6E0BA)
                                  : const Color(0xFFC9B7A0),
                              fontSize: compact ? 10.0 : 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.description?.trim().isNotEmpty == true
                          ? item.description!.trim()
                          : 'Freshly prepared and ready for your next coffee break.',
                      maxLines: descriptionMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xD8F5EDE0),
                        height: 1.5,
                        fontSize: descriptionFontSize,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.content});

  final OurStoryContent content;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final wide = width >= 940;
    final isMobile = width < 760;

    final copy = _AboutCopySlot(content: content);
    final visual = _AboutVisual(content: content, compact: isMobile);

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 5, child: copy),
              SizedBox(width: 28),
              Expanded(flex: 4, child: visual),
            ],
          )
        : Column(
            children: [
              copy,
              SizedBox(height: isMobile ? 18 : 24),
              visual,
            ],
          );
  }
}

class _AboutCopySlot extends StatelessWidget {
  const _AboutCopySlot({required this.content});

  final OurStoryContent content;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          label: content.label,
          headline: content.title,
          description: content.descriptionParagraph1,
        ),
        const SizedBox(height: 22),
        Text(
          content.descriptionParagraph2,
          style: const TextStyle(color: Color(0xC9F5EDE0), height: 1.8),
        ),
      ],
    );
  }
}

class _AboutVisual extends StatelessWidget {
  const _AboutVisual({required this.content, this.compact = false});

  final OurStoryContent content;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final imageUrl = content.imageUrl?.trim();
    final height = compact ? 340.0 : 460.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2C1A10), Color(0xFF120A07)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  'assets/images/valcologo.png',
                  fit: BoxFit.cover,
                ),
              )
            else
              Image.asset('assets/images/valcologo.png', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xB80B0705), Color(0x240B0705)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowOrderingWorksSection extends StatelessWidget {
  const _HowOrderingWorksSection({required this.onPrimaryAction});

  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;
    final columns = width >= 1160
        ? 3
        : width >= 760
        ? 2
        : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          label: 'How Ordering Works',
          title: 'Simple from',
          accent: ' first click.',
          description:
              'This section closes a missing usability gap on the old homepage by explaining the flow in a way that feels premium, clear, and conversion-friendly instead of leaving guests to guess the next step.',
        ),
        const SizedBox(height: 24),
        if (isMobile)
          Column(
            children: [
              for (
                var index = 0;
                index < _HomeScreenState._orderingSteps.length;
                index++
              ) ...[
                _OrderingCard(
                  step: _HomeScreenState._orderingSteps[index].step,
                  title: _HomeScreenState._orderingSteps[index].title,
                  description:
                      _HomeScreenState._orderingSteps[index].description,
                  icon: _HomeScreenState._orderingSteps[index].icon,
                  compact: true,
                ),
                if (index != _HomeScreenState._orderingSteps.length - 1)
                  const SizedBox(height: 14),
              ],
            ],
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: columns == 1 ? 1.38 : 1.04,
            ),
            itemCount: _HomeScreenState._orderingSteps.length,
            itemBuilder: (context, index) {
              final step = _HomeScreenState._orderingSteps[index];
              return _OrderingCard(
                step: step.step,
                title: step.title,
                description: step.description,
                icon: step.icon,
              );
            },
          ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: _ValcoButton(
            label: 'Start Ordering',
            filled: true,
            onPressed: onPrimaryAction,
          ),
        ),
      ],
    );
  }
}

class _OrderingCard extends StatelessWidget {
  const _OrderingCard({
    required this.step,
    required this.title,
    required this.description,
    required this.icon,
    this.compact = false,
  });

  final String step;
  final String title;
  final String description;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isExtraTight = width < 180;
        final isTight = compact || width < 320;
        final padding = isExtraTight
            ? 12.0
            : isTight
            ? 16.0
            : (compact ? 18.0 : 22.0);
        final iconSize = isExtraTight
            ? 34.0
            : isTight
            ? 44.0
            : (compact ? 48.0 : 54.0);
        final stepFontSize = isExtraTight
            ? 16.0
            : isTight
            ? 21.0
            : (compact ? 24.0 : 28.0);
        final titleFontSize = isExtraTight
            ? 14.5
            : isTight
            ? 18.0
            : (compact ? 20.0 : 25.0);
        final headerSpacing = isExtraTight ? 10.0 : (isTight ? 16.0 : 24.0);
        final titleSpacing = isExtraTight ? 6.0 : (isTight ? 8.0 : 12.0);
        final descriptionFontSize = isExtraTight
            ? 10.5
            : isTight
            ? 13.0
            : (compact ? 14.0 : 15.0);
        final descriptionLines = isExtraTight ? 2 : (isTight ? 4 : 6);

        return Container(
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: const Color(0xFF110A07),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x16F5EDE0)),
          ),
          child: Column(
            mainAxisSize: isTight ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x30D4A04A)),
                    ),
                    child: Icon(
                      icon,
                      color: const Color(0xFFD4A04A),
                      size: isTight ? 20 : (compact ? 22 : 24),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      step,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0x66F5EDE0),
                        fontSize: stepFontSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: headerSpacing),
              Text(
                title,
                maxLines: isExtraTight ? 1 : (isTight ? 2 : 3),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFFF5EDE0),
                  fontSize: titleFontSize,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Georgia',
                ),
              ),
              SizedBox(height: titleSpacing),
              if (isTight)
                Text(
                  description,
                  maxLines: descriptionLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xC4F5EDE0),
                    height: 1.6,
                    fontSize: descriptionFontSize,
                  ),
                )
              else
                Expanded(
                  child: Text(
                    description,
                    maxLines: descriptionLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xC4F5EDE0),
                      height: 1.6,
                      fontSize: descriptionFontSize,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ClosingCtaSection extends StatelessWidget {
  const _ClosingCtaSection({
    required this.onPrimaryAction,
    required this.onSecondaryAction,
  });

  final VoidCallback onPrimaryAction;
  final VoidCallback onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF20130D), Color(0xFF4A2C1A)],
        ),
        border: Border.all(color: const Color(0x18F5EDE0)),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      color: Color(0xFFF5EDE0),
                      fontSize: 28,
                      height: 1.08,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Georgia',
                      letterSpacing: 0.2,
                    ),
                    children: [
                      TextSpan(text: 'Ready for your next premium '),
                      TextSpan(
                        text: 'coffee moment?',
                        style: TextStyle(
                          color: Color(0xFFD4A04A),
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'The homepage now guides guests from atmosphere to action more clearly. Continue into the ordering flow or jump to the footer for contact and brand information.',
                  style: TextStyle(color: Color(0xD8F5EDE0), height: 1.7),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ValcoButton(
                        label: 'Order Now',
                        filled: true,
                        onPressed: onPrimaryAction,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ValcoButton(
                        label: 'View Footer',
                        filled: false,
                        onPressed: onSecondaryAction,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 20,
              spacing: 20,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 620,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            color: Color(0xFFF5EDE0),
                            fontSize: 38,
                            height: 1.05,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Georgia',
                            letterSpacing: 0.2,
                          ),
                          children: [
                            TextSpan(text: 'Ready for your next premium '),
                            TextSpan(
                              text: 'coffee moment?',
                              style: TextStyle(
                                color: Color(0xFFD4A04A),
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'The homepage now guides guests from atmosphere to action more clearly. Continue into the ordering flow or jump to the footer for contact and brand information.',
                        style: TextStyle(color: Color(0xD8F5EDE0), height: 1.8),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ValcoButton(
                      label: 'Order Now',
                      filled: true,
                      onPressed: onPrimaryAction,
                    ),
                    _ValcoButton(
                      label: 'View Footer',
                      filled: false,
                      onPressed: onSecondaryAction,
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _FooterSection extends StatelessWidget {
  const _FooterSection({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;

    return Padding(
      padding: EdgeInsets.only(bottom: isMobile ? 16 : 24),
      child: Column(
        children: [
          const Divider(color: Color(0x16F5EDE0)),
          SizedBox(height: isMobile ? 18 : 24),
          if (isMobile)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BrandLogo(),
                      SizedBox(height: 14),
                      Text(
                        'Where every sip feels intentional, every plate feels crafted, and every visit reflects the Valco Cafe premium coffeehouse identity.',
                        style: TextStyle(color: Color(0xB3F5EDE0), height: 1.8),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 22),
                _FooterColumn(
                  title: 'Explore',
                  items: ['Featured Menu', 'Menu Categories', 'About Valco'],
                ),
                SizedBox(height: 18),
                _FooterColumn(
                  title: 'Ordering',
                  items: [
                    'Order Online',
                    'Pickup Flow',
                    'Dine-In Experience',
                    'Guest Support',
                  ],
                ),
                SizedBox(height: 18),
                _FooterColumn(
                  title: 'Visit',
                  items: [
                    'Valencia City',
                    'Daily Cafe Hours',
                    'Warm Hospitality',
                    'Premium Atmosphere',
                  ],
                ),
              ],
            )
          else
            const Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 22,
              spacing: 28,
              children: [
                SizedBox(
                  width: 320,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BrandLogo(),
                      SizedBox(height: 14),
                      Text(
                        'Where every sip feels intentional, every plate feels crafted, and every visit reflects the Valco Cafe premium coffeehouse identity.',
                        style: TextStyle(color: Color(0xB3F5EDE0), height: 1.8),
                      ),
                    ],
                  ),
                ),
                _FooterColumn(
                  title: 'Explore',
                  items: ['Featured Menu', 'Menu Categories', 'About Valco'],
                ),
                _FooterColumn(
                  title: 'Ordering',
                  items: [
                    'Order Online',
                    'Pickup Flow',
                    'Dine-In Experience',
                    'Guest Support',
                  ],
                ),
                _FooterColumn(
                  title: 'Visit',
                  items: [
                    'Valencia City',
                    'Daily Cafe Hours',
                    'Warm Hospitality',
                    'Premium Atmosphere',
                  ],
                ),
              ],
            ),
          SizedBox(height: isMobile ? 18 : 24),
          const Divider(color: Color(0x16F5EDE0)),
          const SizedBox(height: 14),
          if (isMobile)
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '(c) 2026 Valco Cafe. All rights reserved.',
                  style: TextStyle(color: Color(0x99F5EDE0), fontSize: 12),
                ),
                SizedBox(height: 8),
                Text(
                  'Dark coffeehouse design. Responsive Flutter web homepage.',
                  style: TextStyle(color: Color(0x99F5EDE0), fontSize: 12),
                ),
              ],
            )
          else
            const Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 18,
              runSpacing: 10,
              children: [
                Text(
                  '(c) 2026 Valco Cafe. All rights reserved.',
                  style: TextStyle(color: Color(0x99F5EDE0), fontSize: 12),
                ),
                Text(
                  'Dark coffeehouse design. Responsive Flutter web homepage.',
                  style: TextStyle(color: Color(0x99F5EDE0), fontSize: 12),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;

    return SizedBox(
      width: isMobile ? double.infinity : 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFFD4A04A),
              fontSize: 11,
              letterSpacing: 2.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                item,
                style: const TextStyle(color: Color(0xCCF5EDE0), height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSkeletonGrid extends StatelessWidget {
  const _MenuSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 760;
    final columns = width >= 980
        ? 3
        : width >= 760
        ? 2
        : 1;

    if (isMobile) {
      return SizedBox(
        height: 408,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (context, index) => const SizedBox(width: 14),
          itemBuilder: (context, index) => Container(
            width: 274,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: const Color(0xFF1A130F),
            ),
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: columns == 1 ? 1.45 : 1.1,
      ),
      itemCount: 3,
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFF1A130F),
        ),
      ),
    );
  }
}

class _MenuFallback extends StatelessWidget {
  const _MenuFallback({required this.item});

  final MenuPreviewItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2418), Color(0xFF150D09)],
        ),
      ),
      child: Center(
        child: Text(
          item.name.isNotEmpty ? item.name.characters.first.toUpperCase() : 'V',
          style: const TextStyle(
            color: Color(0xFFD4A04A),
            fontSize: 62,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SectionFallback extends StatelessWidget {
  const _SectionFallback({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0906),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x16F5EDE0)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xCCF5EDE0), height: 1.7),
      ),
    );
  }
}
