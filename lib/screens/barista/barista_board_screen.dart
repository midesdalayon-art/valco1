import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/barista_item.dart';
import '../../models/barista_order.dart';
import '../../models/notification_sound_setting.dart';
import '../../state/auth_controller.dart';
import '../login_screen.dart';

class BaristaBoardScreen extends StatefulWidget {
  const BaristaBoardScreen({super.key, required this.authController});

  static const routeName = '/barista';

  final AuthController authController;

  @override
  State<BaristaBoardScreen> createState() => _BaristaBoardScreenState();
}

class _BaristaBoardScreenState extends State<BaristaBoardScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const Duration _queuePollInterval = Duration(seconds: 5);
  static const Duration _clockTick = Duration(seconds: 1);
  static const String _fallbackSoundPreset = 'bell';

  final AudioPlayer _audioPlayer = AudioPlayer();
  final ScrollController _pendingScrollController = ScrollController();
  final ScrollController _inProgressScrollController = ScrollController();
  final ScrollController _readyScrollController = ScrollController();
  final ScrollController _historyScrollController = ScrollController();
  final ScrollController _selectedOrderScrollController = ScrollController();
  final TextEditingController _historySearchController =
      TextEditingController();

  final Map<int, _StationOrder> _ordersById = <int, _StationOrder>{};
  final Set<int> _newOrderIds = <int>{};
  final Set<int> _playedSoundOrderIds = <int>{};
  final Set<int> _syncingOrderIds = <int>{};
  final List<_HistoryEntry> _historyLog = <_HistoryEntry>[];

  late final AnimationController _livePulseController;

  Timer? _queuePollTimer;
  Timer? _clockTimer;

  DateTime _now = DateTime.now();
  bool _muted = false;
  bool _soundEnabled = false;
  bool _isPrimingSound = false;
  bool _hasLoadedInitialQueue = false;
  bool _isForeground = true;
  bool _isLoading = true;
  String? _errorMessage;
  NotificationSoundSetting? _notificationSoundSetting;
  _StationTab _currentTab = _StationTab.orderBoard;
  _HistoryFilter _historyFilter = _HistoryFilter.all;
  String _historyQuery = '';
  int? _selectedOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _livePulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.7,
      upperBound: 1.0,
    )..repeat(reverse: true);
    _historySearchController.addListener(() {
      setState(() {
        _historyQuery = _historySearchController.text.trim();
      });
    });
    unawaited(_loadNotificationSoundSettings());
    _loadQueue(showLoader: true);
    _clockTimer = Timer.periodic(_clockTick, (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
    _resumePolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _queuePollTimer?.cancel();
    _clockTimer?.cancel();
    _livePulseController.dispose();
    _audioPlayer.dispose();
    _pendingScrollController.dispose();
    _inProgressScrollController.dispose();
    _readyScrollController.dispose();
    _historyScrollController.dispose();
    _selectedOrderScrollController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = state == AppLifecycleState.resumed;
    if (_isForeground == isForeground) {
      return;
    }

    _isForeground = isForeground;

    if (_isForeground) {
      _resumePolling();
      unawaited(_loadQueue());
    } else {
      _pausePolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;

    if (!widget.authController.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final activeOrders = _activeOrders;
    final pendingOrders = _ordersFor(_StationStatus.pending);
    final inProgressOrders = _ordersFor(_StationStatus.inProgress);
    final readyOrders = _ordersFor(_StationStatus.ready);
    final delayedCount = activeOrders
        .where((order) => order.isDelayed(_now))
        .length;
    final readyCount = readyOrders.length;
    final boardCount = activeOrders.length + readyCount;
    final completedCount = _historyLog.length;
    final averageMinutes = _historyLog.isEmpty
        ? 0
        : (_historyLog.fold<int>(
                    0,
                    (sum, entry) => sum + entry.duration.inMinutes,
                  ) /
                  _historyLog.length)
              .round();

    return Scaffold(
      backgroundColor: _StationPalette.bg,
      body: SafeArea(
        child: DecoratedBox(
          decoration: const BoxDecoration(color: _StationPalette.bg),
          child: Column(
            children: [
              _TopBar(
                userName: user.name,
                initials: _initialsFromName(user.name),
                clockText: _formatClock(_now),
                livePulse: _livePulseController,
                muted: _muted,
                soundEnabled: _soundEnabled,
                isPrimingSound: _isPrimingSound,
                onEnableSound: _enableSound,
                onToggleMute: () {
                  setState(() {
                    _muted = !_muted;
                  });
                },
                onSignOut: _confirmSignOut,
              ),
              _StatsStrip(
                pendingCount: pendingOrders.length,
                inProgressCount: inProgressOrders.length,
                readyCount: readyCount,
                delayedCount: delayedCount,
                averageMinutes: averageMinutes,
              ),
              _TabBar(
                currentTab: _currentTab,
                activeCount: boardCount,
                completedCount: completedCount,
                hasSelectedOrder: _selectedOrder != null,
                onTabSelected: (tab) {
                  setState(() {
                    _currentTab =
                        tab == _StationTab.selectedOrder ||
                            tab == _StationTab.stationNotes
                        ? _StationTab.orderBoard
                        : tab;
                  });
                },
              ),
              Expanded(
                child: _isLoading && _ordersById.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _buildCurrentTab(
                        pendingOrders: pendingOrders,
                        inProgressOrders: inProgressOrders,
                        readyOrders: readyOrders,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab({
    required List<_StationOrder> pendingOrders,
    required List<_StationOrder> inProgressOrders,
    required List<_StationOrder> readyOrders,
  }) {
    if (_errorMessage != null && _ordersById.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _errorMessage!,
            style: _StationTypography.body.copyWith(
              color: _StationPalette.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return switch (_currentTab) {
      _StationTab.orderBoard => _OrderBoardView(
        pendingOrders: pendingOrders,
        inProgressOrders: inProgressOrders,
        readyOrders: readyOrders,
        pendingScrollController: _pendingScrollController,
        inProgressScrollController: _inProgressScrollController,
        readyScrollController: _readyScrollController,
        syncingOrderIds: _syncingOrderIds,
        newOrderIds: _newOrderIds,
        now: _now,
        onStart: _startOrder,
        onDone: _completeOrder,
        selectedOrderId: null,
        onSelectOrder: _selectOrder,
      ),
      _StationTab.shiftHistory => _ShiftHistoryView(
        entries: _filteredHistory,
        queryController: _historySearchController,
        currentFilter: _historyFilter,
        scrollController: _historyScrollController,
        onFilterSelected: (filter) {
          setState(() {
            _historyFilter = filter;
          });
        },
        onExport: () => _showSnack('Export coming soon'),
      ),
      _StationTab.stationNotes || _StationTab.selectedOrder => _OrderBoardView(
        pendingOrders: pendingOrders,
        inProgressOrders: inProgressOrders,
        readyOrders: readyOrders,
        pendingScrollController: _pendingScrollController,
        inProgressScrollController: _inProgressScrollController,
        readyScrollController: _readyScrollController,
        syncingOrderIds: _syncingOrderIds,
        newOrderIds: _newOrderIds,
        now: _now,
        onStart: _startOrder,
        onDone: _completeOrder,
        selectedOrderId: null,
        onSelectOrder: _selectOrder,
      ),
    };
  }

  List<_StationOrder> get _activeOrders => _ordersById.values
      .where(
        (order) =>
            order.status == _StationStatus.pending ||
            order.status == _StationStatus.inProgress,
      )
      .toList(growable: false);

  _StationOrder? get _selectedOrder {
    final selectedId = _selectedOrderId;
    if (selectedId == null) return null;
    return _ordersById[selectedId];
  }

  List<_HistoryEntry> get _filteredHistory {
    final query = _historyQuery.toLowerCase();

    return _historyLog
        .where((entry) {
          final matchesQuery =
              query.isEmpty ||
              entry.orderNumber.toLowerCase().contains(query) ||
              entry.itemsLabel.toLowerCase().contains(query);
          final matchesFilter = switch (_historyFilter) {
            _HistoryFilter.all => true,
            _HistoryFilter.dineIn => entry.type == 'Dine In',
            _HistoryFilter.takeaway => entry.type == 'Takeaway',
            _HistoryFilter.delivery => entry.type == 'Delivery',
          };
          return matchesQuery && matchesFilter;
        })
        .toList(growable: false);
  }

  List<_StationOrder> _ordersFor(_StationStatus status) {
    final orders = _ordersById.values
        .where((order) => order.status == status)
        .toList(growable: false);

    orders.sort((first, second) {
      if (status == _StationStatus.completed) {
        return second.statusSince.compareTo(first.statusSince);
      }

      return first.statusSince.compareTo(second.statusSince);
    });

    return orders;
  }

  Future<void> _loadQueue({bool showLoader = false}) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) {
      return;
    }

    if (showLoader) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final remoteOrders = await widget.authController.apiService
          .getBaristaQueue(token);
      _debugLogFetchedOrders(remoteOrders);
      if (!mounted) {
        return;
      }

      final newOrderIds = _mergeRemoteOrders(remoteOrders);
      final shouldPlaySound =
          _hasLoadedInitialQueue &&
          newOrderIds.isNotEmpty &&
          _isForeground &&
          !_muted &&
          _soundEnabled;
      if (shouldPlaySound) {
        await _loadNotificationSoundSettings(force: true);
        final idsToPlay = newOrderIds
            .where((id) => !_playedSoundOrderIds.contains(id))
            .toList(growable: false);
        if (idsToPlay.isNotEmpty) {
          _playedSoundOrderIds.addAll(idsToPlay);
          unawaited(_playConfiguredNewOrderSound());
        }
      }

      setState(() {
        _isLoading = false;
        _errorMessage = null;
        _newOrderIds.addAll(newOrderIds);
      });
      _hasLoadedInitialQueue = true;

      if (newOrderIds.isNotEmpty) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) {
            return;
          }
          setState(() {
            _newOrderIds.removeAll(newOrderIds);
          });
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
      _showSnack(_errorMessage!);
    }
  }

  Future<void> _loadNotificationSoundSettings({bool force = false}) async {
    if (!force && _notificationSoundSetting != null) {
      return;
    }

    final token = widget.authController.token;
    if (token == null || token.isEmpty) return;

    try {
      final setting = await widget.authController.apiService
          .fetchBaristaNotificationSoundSettings(token);
      if (!mounted) return;
      setState(() {
        _notificationSoundSetting = setting;
      });
    } catch (_) {
      // Keep working with fallback sounds if settings cannot be fetched.
    }
  }

  String _presetSoundAsset(String preset) {
    switch (preset) {
      case 'chime':
        return 'sounds/chime.wav';
      case 'alert':
        return 'sounds/alert.wav';
      case 'bell':
      default:
        return 'sounds/bell.wav';
    }
  }

  Future<void> _playPresetSound([String? preset]) async {
    await _audioPlayer.stop();
    await _audioPlayer.play(
      AssetSource(_presetSoundAsset(preset ?? _fallbackSoundPreset)),
    );
  }

  Future<void> _playConfiguredNewOrderSound() async {
    try {
      final setting = _notificationSoundSetting;
      if (setting != null &&
          setting.usesCustomSound &&
          (setting.customUrl ?? '').isNotEmpty) {
        try {
          await _audioPlayer.stop();
          await _audioPlayer.play(UrlSource(setting.customUrl!));
          return;
        } catch (_) {
          await _playPresetSound(setting.preset);
          return;
        }
      }

      await _playPresetSound(setting?.preset ?? _fallbackSoundPreset);
    } catch (_) {
      // The station should continue working even if sound playback fails.
    }
  }

  Future<void> _enableSound() async {
    if (_isPrimingSound) return;

    setState(() {
      _isPrimingSound = true;
    });

    await _loadNotificationSoundSettings(force: true);

    try {
      await _audioPlayer.setVolume(0);
      await _playConfiguredNewOrderSound();
      await _audioPlayer.stop();
      await _audioPlayer.setVolume(1);
      if (!mounted) return;
      setState(() {
        _soundEnabled = true;
      });
      _showSnack('New order sound enabled.');
    } catch (_) {
      if (!mounted) return;
      _showSnack('Unable to enable browser sound yet. Try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isPrimingSound = false;
        });
      }
    }
  }

  Set<int> _mergeRemoteOrders(List<BaristaOrder> remoteOrders) {
    final seenIds = <int>{};
    final newIds = <int>{};
    final nextOrders = <int, _StationOrder>{};
    final observedAt = DateTime.now();

    for (final remoteOrder in remoteOrders) {
      final remoteStatus = _StationStatus.fromOrder(remoteOrder);
      if (remoteStatus == _StationStatus.completed) {
        final previous = _ordersById[remoteOrder.id];
        if (previous != null &&
            !_historyLog.any((entry) => entry.orderId == previous.id)) {
          _historyLog.insert(0, _HistoryEntry.fromOrder(previous, observedAt));
        }
        continue;
      }

      seenIds.add(remoteOrder.id);
      final previous = _ordersById[remoteOrder.id];

      if (previous != null &&
          _syncingOrderIds.contains(remoteOrder.id) &&
          previous.status != _StationStatus.ready &&
          previous.status != remoteStatus) {
        nextOrders[remoteOrder.id] = previous;
        continue;
      }

      final nextOrder = _StationOrder.fromRemote(
        remoteOrder,
        observedAt: observedAt,
        previous: previous,
      );

      nextOrders[remoteOrder.id] = nextOrder;

      if (previous == null &&
          (nextOrder.status == _StationStatus.pending ||
              nextOrder.status == _StationStatus.inProgress ||
              nextOrder.status == _StationStatus.ready)) {
        newIds.add(remoteOrder.id);
      }
    }

    for (final previous in _ordersById.values) {
      if (seenIds.contains(previous.id)) {
        continue;
      }

      if (previous.status == _StationStatus.inProgress &&
          _syncingOrderIds.contains(previous.id)) {
        nextOrders[previous.id] = previous;
      }
    }

    _ordersById
      ..clear()
      ..addAll(nextOrders);

    _syncSelectedOrder();

    _debugLogColumnAssignments();

    return newIds;
  }

  Future<void> _startOrder(_StationOrder order) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty || _syncingOrderIds.contains(order.id)) {
      return;
    }

    final previous = order;
    final optimistic = previous.copyWith(
      status: _StationStatus.inProgress,
      startedAt: DateTime.now(),
    );

    setState(() {
      _ordersById[order.id] = optimistic;
      _syncingOrderIds.add(order.id);
      _newOrderIds.remove(order.id);
    });

    try {
      final updated = await widget.authController.apiService.updateOrderStatus(
        token,
        order.id,
        'preparing',
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _ordersById[order.id] = optimistic.mergeRemote(updated);
        _syncingOrderIds.remove(order.id);
      });
      await _loadQueue();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _ordersById[order.id] = previous;
        _syncingOrderIds.remove(order.id);
      });
      _showSnack(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _completeOrder(_StationOrder order) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty || _syncingOrderIds.contains(order.id)) {
      return;
    }

    final completedAt = DateTime.now();
    final previous = order;
    final optimistic = previous.copyWith(
      status: _StationStatus.ready,
      completedAt: completedAt,
    );

    setState(() {
      _ordersById[order.id] = optimistic;
      _syncingOrderIds.add(order.id);
    });

    try {
      await widget.authController.apiService.updateOrderStatus(
        token,
        order.id,
        'ready',
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _syncingOrderIds.remove(order.id);
      });
      await _loadQueue();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _ordersById[order.id] = previous;
        _syncingOrderIds.remove(order.id);
      });
      _showSnack(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _selectOrder(_StationOrder order) {
    setState(() {
      _selectedOrderId = order.id;
    });
  }

  void _syncSelectedOrder() {
    final selectedId = _selectedOrderId;
    if (selectedId != null && _ordersById.containsKey(selectedId)) {
      return;
    }

    final nextSelected =
        [
          ..._ordersFor(_StationStatus.pending),
          ..._ordersFor(_StationStatus.inProgress),
          ..._ordersFor(_StationStatus.ready),
        ].cast<_StationOrder?>().firstWhere(
          (order) => order != null,
          orElse: () => null,
        );

    _selectedOrderId = nextSelected?.id;
  }

  void _resumePolling() {
    _queuePollTimer?.cancel();
    _queuePollTimer = Timer.periodic(_queuePollInterval, (_) {
      if (_isForeground) {
        unawaited(_loadQueue());
      }
    });
  }

  void _pausePolling() {
    _queuePollTimer?.cancel();
    _queuePollTimer = null;
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: _StationPalette.surface2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _StationPalette.borderMid),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('End your shift?', style: _StationTypography.sectionTitle),
                const SizedBox(height: 10),
                Text(
                  'You will be signed out of the barista station.',
                  style: _StationTypography.body.copyWith(
                    color: _StationPalette.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Cancel',
                        style: _StationTypography.buttonLabel.copyWith(
                          color: _StationPalette.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: _StationPalette.red,
                        foregroundColor: _StationPalette.textPrimary,
                        minimumSize: const Size(112, 48),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(
                        'SIGN OUT',
                        style: _StationTypography.buttonLabel.copyWith(
                          color: _StationPalette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldSignOut != true || !mounted) {
      return;
    }

    await widget.authController.logout();
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
  }

  // ignore: unused_element
  Future<void> _showCreateNoteDialog() async {
    _showSnack('Station notes have been replaced by Selected Order details.');
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _StationPalette.surface3,
          content: Text(
            message,
            style: _StationTypography.body.copyWith(
              color: _StationPalette.textPrimary,
            ),
          ),
        ),
      );
  }

  void _debugLogFetchedOrders(List<BaristaOrder> orders) {
    debugPrint('[BaristaBoard] fetched orders: ${orders.length}');
    for (final order in orders) {
      debugPrint(
        '[BaristaBoard] order ${order.id} ${order.orderNumber} '
        'mapped_status=${order.status} raw_status=${order.rawStatus ?? '-'} '
        'payment_status=${order.paymentStatus ?? '-'} '
        'column=${_StationStatus.fromOrder(order).name}',
      );
    }
  }

  void _debugLogColumnAssignments() {
    final pending = _ordersFor(
      _StationStatus.pending,
    ).map((order) => '${order.id}:${order.orderNumber}').join(', ');
    final inProgress = _ordersFor(
      _StationStatus.inProgress,
    ).map((order) => '${order.id}:${order.orderNumber}').join(', ');
    final ready = _ordersFor(
      _StationStatus.ready,
    ).map((order) => '${order.id}:${order.orderNumber}').join(', ');

    debugPrint('[BaristaBoard] pending column: [$pending]');
    debugPrint('[BaristaBoard] in_progress column: [$inProgress]');
    debugPrint('[BaristaBoard] ready column: [$ready]');
  }

  // ignore: unused_element
  List<_StationNote> _seedNotes() {
    return const [
      _StationNote(
        title: 'Allergen alerts',
        tag: _NoteTag.red,
        blocks: [
          _NoteBlock(
            kind: _NoteBlockKind.alert,
            label: 'DAIRY',
            content:
                'Flag all dairy requests clearly. Offer oat milk as the first substitute when available.',
          ),
          _NoteBlock(
            kind: _NoteBlockKind.alert,
            label: 'NUTS',
            content:
                'Biscoff frappe garnish station has shared surfaces. Wipe down before handling allergy-sensitive drinks.',
          ),
        ],
      ),
      _StationNote(
        title: 'Machine notes',
        tag: _NoteTag.amber,
        blocks: [
          _NoteBlock(
            kind: _NoteBlockKind.warn,
            label: 'GRINDER',
            content:
                'Espresso grinder dial is running one click finer than standard. Recalibrate after the next deep clean.',
          ),
          _NoteBlock(
            kind: _NoteBlockKind.warn,
            label: 'STEAM WAND',
            content:
                'Left steam wand pressure drops after long milk runs. Purge for 3 seconds before the next pitcher.',
          ),
        ],
      ),
      _StationNote(
        title: 'Shift reminders',
        tag: _NoteTag.blue,
        blocks: [
          _NoteBlock(
            kind: _NoteBlockKind.info,
            label: 'SPECIAL',
            content:
                'Push the caramel cold brew add-on today. Restock lids, matcha powder, and takeaway sleeves before 18:00.',
          ),
          _NoteBlock(
            kind: _NoteBlockKind.info,
            label: 'TEAM',
            content:
                'Late rush handoff at 17:30. Keep one machine lane free for delivery orders during the swap.',
          ),
        ],
      ),
      _StationNote(
        title: 'VIP regulars',
        tag: _NoteTag.green,
        blocks: [
          _NoteBlock(
            kind: _NoteBlockKind.info,
            label: 'REGULAR',
            content:
                'Mia prefers less ice on caramel drinks. Sir Anton likes cappuccino extra hot with light foam.',
          ),
        ],
      ),
    ];
  }

  String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return 'VC';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatClock(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final second = value.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}

enum _StationTab { orderBoard, shiftHistory, stationNotes, selectedOrder }

enum _StationStatus {
  pending,
  inProgress,
  ready,
  completed;

  static _StationStatus fromOrder(BaristaOrder order) {
    return switch (order.status.toLowerCase()) {
      'paid' => _StationStatus.pending,
      'preparing' => _StationStatus.inProgress,
      'ready' => _StationStatus.ready,
      'completed' ||
      'out_for_delivery' ||
      'delivered' => _StationStatus.completed,
      _ => _StationStatus.pending,
    };
  }
}

enum _HistoryFilter {
  all('All'),
  dineIn('Dine In'),
  takeaway('Takeaway'),
  delivery('Delivery');

  const _HistoryFilter(this.label);

  final String label;
}

// ignore: unused_element
enum _NoteTag {
  red('RED', _StationPalette.red, _StationPalette.redBg),
  amber('AMBER', _StationPalette.amber, _StationPalette.amberBg),
  blue('BLUE', _StationPalette.blue, _StationPalette.blueBg),
  green('GREEN', _StationPalette.green, _StationPalette.greenBg);

  const _NoteTag(this.label, this.color, this.backgroundColor);

  final String label;
  final Color color;
  final Color backgroundColor;
}

// ignore: unused_element
enum _NoteBlockKind { alert, warn, info }

class _StationOrder {
  const _StationOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.type,
    required this.customerName,
    required this.guestPhone,
    required this.customerPhone,
    required this.customerNotes,
    required this.source,
    required this.items,
    required this.specialInstructions,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
  });

  final int id;
  final String orderNumber;
  final _StationStatus status;
  final String type;
  final String customerName;
  final String guestPhone;
  final String customerPhone;
  final String customerNotes;
  final String source;
  final List<BaristaItem> items;
  final String specialInstructions;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  factory _StationOrder.fromRemote(
    BaristaOrder order, {
    required DateTime observedAt,
    _StationOrder? previous,
  }) {
    final status = _StationStatus.fromOrder(order);
    final startedAt = status == _StationStatus.inProgress
        ? order.preparationStartedAt ?? previous?.startedAt ?? observedAt
        : previous?.startedAt;
    final completedAt = status == _StationStatus.ready
        ? order.preparedAt ??
              order.completedAt ??
              previous?.completedAt ??
              observedAt
        : order.completedAt ?? previous?.completedAt;

    return _StationOrder(
      id: order.id,
      orderNumber: order.orderNumber.isEmpty
          ? '#${order.id.toString().padLeft(3, '0')}'
          : order.orderNumber,
      status: status,
      type: _formatOrderType(order.type),
      customerName: order.customerName?.trim().isNotEmpty == true
          ? order.customerName!.trim()
          : 'Walk-in Customer',
      guestPhone: order.customerPhone?.trim() ?? order.guestPhone?.trim() ?? '',
      customerPhone: order.customerPhone?.trim() ?? '',
      customerNotes: order.customerNotes?.trim() ?? '',
      source: _formatSource(order.source),
      items: order.items,
      specialInstructions: order.specialInstructions,
      createdAt: order.createdAt,
      startedAt: startedAt,
      completedAt: completedAt,
    );
  }

  _StationOrder copyWith({
    _StationStatus? status,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return _StationOrder(
      id: id,
      orderNumber: orderNumber,
      status: status ?? this.status,
      type: type,
      customerName: customerName,
      guestPhone: guestPhone,
      customerPhone: customerPhone,
      customerNotes: customerNotes,
      source: source,
      items: items,
      specialInstructions: specialInstructions,
      createdAt: createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  _StationOrder mergeRemote(BaristaOrder order) {
    return _StationOrder(
      id: id,
      orderNumber: order.orderNumber.isEmpty ? orderNumber : order.orderNumber,
      status: status,
      type: _formatOrderType(order.type),
      customerName: order.customerName?.trim().isNotEmpty == true
          ? order.customerName!.trim()
          : customerName,
      guestPhone: order.guestPhone?.trim().isNotEmpty == true
          ? order.guestPhone!.trim()
          : guestPhone,
      customerPhone: order.customerPhone?.trim().isNotEmpty == true
          ? order.customerPhone!.trim()
          : customerPhone,
      customerNotes: order.customerNotes?.trim().isNotEmpty == true
          ? order.customerNotes!.trim()
          : customerNotes,
      source: _formatSource(order.source).isEmpty
          ? source
          : _formatSource(order.source),
      items: order.items,
      specialInstructions: order.specialInstructions,
      createdAt: order.createdAt,
      startedAt: startedAt,
      completedAt: completedAt,
    );
  }

  DateTime get statusSince {
    return switch (status) {
      _StationStatus.pending => createdAt,
      _StationStatus.inProgress => startedAt ?? createdAt,
      _StationStatus.ready => completedAt ?? startedAt ?? createdAt,
      _StationStatus.completed => completedAt ?? createdAt,
    };
  }

  bool isDelayed(DateTime now) {
    final difference = now.difference(statusSince);
    return switch (status) {
      _StationStatus.pending => difference > const Duration(minutes: 5),
      _StationStatus.inProgress => difference > const Duration(minutes: 10),
      _StationStatus.ready => false,
      _StationStatus.completed => false,
    };
  }

  Duration get duration {
    final end = completedAt ?? DateTime.now();
    final start = startedAt ?? createdAt;
    return end.difference(start);
  }

  String get mainItemLabel {
    if (items.isEmpty) {
      return 'Order details unavailable';
    }
    final first = items.first;
    return first.quantity > 1 ? '${first.name} x${first.quantity}' : first.name;
  }

  int get extraItemCount {
    if (items.length <= 1) {
      return 0;
    }
    return items.skip(1).fold<int>(0, (sum, item) => sum + item.quantity);
  }

  bool get hasCustomerNote => customerNotes.trim().isNotEmpty;

  bool get hasImportantPrepNote {
    final note = customerNotes.toLowerCase();
    return const [
      'allergy',
      'dairy',
      'oat milk',
      'less sugar',
      'no ice',
      'extra hot',
    ].any(note.contains);
  }

  static String _formatOrderType(String raw) {
    return switch (raw.toLowerCase()) {
      'dine_in' => 'Dine In',
      'pickup' => 'Takeaway',
      'delivery' => 'Delivery',
      _ =>
        raw
            .split('_')
            .where((part) => part.isNotEmpty)
            .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
            .join(' '),
    };
  }

  static String _formatSource(String? raw) {
    final value = (raw ?? '').trim().toLowerCase();
    return switch (value) {
      'cashier' || 'pos' || 'kiosk' => 'POS',
      'mobile' || 'mobile_app' || 'app' || 'customer_app' => 'Mobile',
      _ =>
        value.isEmpty
            ? ''
            : value
                  .split('_')
                  .where((part) => part.isNotEmpty)
                  .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
                  .join(' '),
    };
  }
}

class _HistoryEntry {
  const _HistoryEntry({
    required this.orderId,
    required this.orderNumber,
    required this.type,
    required this.itemsLabel,
    required this.completedAt,
    required this.duration,
    required this.delayed,
  });

  final int orderId;
  final String orderNumber;
  final String type;
  final String itemsLabel;
  final DateTime completedAt;
  final Duration duration;
  final bool delayed;

  factory _HistoryEntry.fromOrder(_StationOrder order, DateTime completedAt) {
    return _HistoryEntry(
      orderId: order.id,
      orderNumber: order.orderNumber,
      type: order.type,
      itemsLabel: order.items.map((item) => item.name).join(', '),
      completedAt: completedAt,
      duration: completedAt.difference(order.startedAt ?? order.createdAt),
      delayed: order.isDelayed(completedAt),
    );
  }
}

// ignore: unused_element
class _StationNote {
  const _StationNote({
    required this.title,
    required this.tag,
    required this.blocks,
  });

  final String title;
  final _NoteTag tag;
  final List<_NoteBlock> blocks;
}

// ignore: unused_element
class _NoteBlock {
  const _NoteBlock({
    required this.kind,
    required this.label,
    required this.content,
  });

  final _NoteBlockKind kind;
  final String label;
  final String content;
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.userName,
    required this.initials,
    required this.clockText,
    required this.livePulse,
    required this.muted,
    required this.soundEnabled,
    required this.isPrimingSound,
    required this.onEnableSound,
    required this.onToggleMute,
    required this.onSignOut,
  });

  final String userName;
  final String initials;
  final String clockText;
  final AnimationController livePulse;
  final bool muted;
  final bool soundEnabled;
  final bool isPrimingSound;
  final Future<void> Function() onEnableSound;
  final VoidCallback onToggleMute;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: _StationPalette.surface1,
        border: Border(bottom: BorderSide(color: _StationPalette.borderSubtle)),
      ),
      child: Row(
        children: [
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'VALCO ',
                  style: _StationTypography.brand.copyWith(
                    color: _StationPalette.amber,
                  ),
                ),
                TextSpan(
                  text: 'CAFE',
                  style: _StationTypography.brand.copyWith(
                    color: _StationPalette.textPrimary.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _StationPalette.surface2,
              borderRadius: BorderRadius.circular(999),
              border: const Border.fromBorderSide(
                BorderSide(color: _StationPalette.borderMid),
              ),
            ),
            child: Row(
              children: [
                Text(clockText, style: _StationTypography.clock),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _StationPalette.greenBg,
                    borderRadius: BorderRadius.circular(999),
                    border: const Border.fromBorderSide(
                      BorderSide(color: _StationPalette.borderMid),
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedBuilder(
                        animation: livePulse,
                        builder: (context, child) {
                          return Opacity(
                            opacity: livePulse.value,
                            child: Transform.scale(
                              scale: livePulse.value,
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _StationPalette.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'LIVE',
                        style: _StationTypography.micro.copyWith(
                          color: _StationPalette.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _UserChip(userName: userName, initials: initials),
          if (!soundEnabled) ...[
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: isPrimingSound
                  ? null
                  : () {
                      onEnableSound();
                    },
              icon: Icon(
                isPrimingSound
                    ? Icons.hourglass_top_rounded
                    : Icons.notifications_active_outlined,
                size: 18,
              ),
              label: Text(
                isPrimingSound ? 'ENABLING...' : 'ENABLE SOUND',
                style: _StationTypography.micro.copyWith(
                  color: _StationPalette.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(width: 10),
          IconButton(
            onPressed: onToggleMute,
            icon: Icon(
              muted ? Icons.volume_off : Icons.volume_up,
              color: _StationPalette.textPrimary,
            ),
            tooltip: muted ? 'Unmute' : 'Mute',
          ),
          const SizedBox(width: 4),
          TextButton.icon(
            onPressed: onSignOut,
            style: TextButton.styleFrom(
              foregroundColor: _StationPalette.red,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            icon: const Icon(Icons.arrow_outward, size: 18),
            label: Text(
              'SIGN OUT',
              style: _StationTypography.buttonLabel.copyWith(
                color: _StationPalette.red,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.userName, required this.initials});

  final String userName;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _StationPalette.surface2,
          borderRadius: BorderRadius.circular(999),
          border: const Border.fromBorderSide(
            BorderSide(color: _StationPalette.borderMid),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _StationPalette.amberBg,
                borderRadius: BorderRadius.circular(999),
                border: const Border.fromBorderSide(
                  BorderSide(color: _StationPalette.borderMid),
                ),
              ),
              child: Text(initials, style: _StationTypography.userAvatar),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _StationTypography.body.copyWith(
                      fontSize: 12,
                      color: _StationPalette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'ON SHIFT',
                    style: _StationTypography.micro.copyWith(
                      color: _StationPalette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.pendingCount,
    required this.inProgressCount,
    required this.readyCount,
    required this.delayedCount,
    required this.averageMinutes,
    // ignore: unused_element_parameter
    this.completedCount,
  });

  final int pendingCount;
  final int inProgressCount;
  final int readyCount;
  final int? completedCount;
  final int delayedCount;
  final int averageMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      decoration: const BoxDecoration(
        color: _StationPalette.surface1,
        border: Border(bottom: BorderSide(color: _StationPalette.borderSubtle)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatCell(
              label: 'PENDING',
              value: '$pendingCount',
              dotColor: _StationPalette.amber,
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatCell(
              label: 'IN PROGRESS',
              value: '$inProgressCount',
              dotColor: _StationPalette.blue,
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatCell(
              label: 'READY',
              value: '$readyCount',
              dotColor: _StationPalette.green,
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatCell(
              label: 'DELAYED',
              value: '$delayedCount',
              dotColor: _StationPalette.red,
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatCell(
              label: 'AVG. TIME',
              value: '${averageMinutes}m',
              dotColor: _StationPalette.purple,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.dotColor,
  });

  final String label;
  final String value;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: _StationTypography.statValue),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: _StationTypography.micro.copyWith(
                    color: _StationPalette.textHint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.currentTab,
    required this.activeCount,
    required this.completedCount,
    // ignore: unused_element_parameter
    required this.hasSelectedOrder,
    required this.onTabSelected,
  });

  final _StationTab currentTab;
  final int activeCount;
  final int completedCount;
  final bool hasSelectedOrder;
  final ValueChanged<_StationTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: _StationPalette.surface1,
        border: Border(bottom: BorderSide(color: _StationPalette.borderSubtle)),
      ),
      child: Row(
        children: [
          _TabButton(
            label: 'ORDER BOARD',
            tab: _StationTab.orderBoard,
            currentTab: currentTab,
            badgeText: '$activeCount',
            onTap: onTabSelected,
          ),
          _TabButton(
            label: 'ACTIVITY LOG',
            tab: _StationTab.shiftHistory,
            currentTab: currentTab,
            badgeText: '$completedCount',
            onTap: onTabSelected,
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.tab,
    required this.currentTab,
    required this.badgeText,
    required this.onTap,
  });

  final String label;
  final _StationTab tab;
  final _StationTab currentTab;
  final String? badgeText;
  final ValueChanged<_StationTab> onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = tab == currentTab;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(tab),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? _StationPalette.amber : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: _StationTypography.tabLabel.copyWith(
                  color: isActive
                      ? _StationPalette.amber
                      : _StationPalette.textHint,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? _StationPalette.amberBg
                        : _StationPalette.surface3,
                    borderRadius: BorderRadius.circular(999),
                    border: const Border.fromBorderSide(
                      BorderSide(color: _StationPalette.borderMid),
                    ),
                  ),
                  child: Text(
                    badgeText!,
                    style: _StationTypography.micro.copyWith(
                      color: isActive
                          ? _StationPalette.amber
                          : _StationPalette.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderBoardView extends StatelessWidget {
  const _OrderBoardView({
    required this.pendingOrders,
    required this.inProgressOrders,
    required this.readyOrders,
    this.pendingScrollController,
    this.inProgressScrollController,
    this.readyScrollController,
    required this.syncingOrderIds,
    required this.newOrderIds,
    required this.now,
    required this.onStart,
    required this.onDone,
    required this.selectedOrderId,
    required this.onSelectOrder,
    // ignore: unused_element_parameter
    this.completedOrders,
    // ignore: unused_element_parameter
    this.completedScrollController,
  });

  final List<_StationOrder> pendingOrders;
  final List<_StationOrder> inProgressOrders;
  final List<_StationOrder> readyOrders;
  final List<_StationOrder>? completedOrders;
  final ScrollController? pendingScrollController;
  final ScrollController? inProgressScrollController;
  final ScrollController? readyScrollController;
  final ScrollController? completedScrollController;
  final Set<int> syncingOrderIds;
  final Set<int> newOrderIds;
  final DateTime now;
  final Future<void> Function(_StationOrder order) onStart;
  final Future<void> Function(_StationOrder order) onDone;
  final int? selectedOrderId;
  final ValueChanged<_StationOrder> onSelectOrder;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _OrderColumn(
            label: 'PENDING',
            color: _StationPalette.amber,
            orders: pendingOrders,
            scrollController: pendingScrollController,
            syncingOrderIds: syncingOrderIds,
            newOrderIds: newOrderIds,
            now: now,
            onStart: onStart,
            onDone: onDone,
            selectedOrderId: selectedOrderId,
            onSelectOrder: onSelectOrder,
          ),
        ),
        const _VerticalDivider(),
        Expanded(
          child: _OrderColumn(
            label: 'IN PROGRESS',
            color: _StationPalette.blue,
            orders: inProgressOrders,
            scrollController: inProgressScrollController,
            syncingOrderIds: syncingOrderIds,
            newOrderIds: newOrderIds,
            now: now,
            onStart: onStart,
            onDone: onDone,
            selectedOrderId: selectedOrderId,
            onSelectOrder: onSelectOrder,
          ),
        ),
        const _VerticalDivider(),
        Expanded(
          child: _OrderColumn(
            label: 'READY',
            color: _StationPalette.green,
            orders: readyOrders,
            scrollController:
                readyScrollController ?? completedScrollController,
            syncingOrderIds: syncingOrderIds,
            newOrderIds: newOrderIds,
            now: now,
            onStart: onStart,
            onDone: onDone,
            selectedOrderId: selectedOrderId,
            onSelectOrder: onSelectOrder,
          ),
        ),
      ],
    );
  }
}

class _OrderColumn extends StatelessWidget {
  const _OrderColumn({
    required this.label,
    required this.color,
    required this.orders,
    required this.scrollController,
    required this.syncingOrderIds,
    required this.newOrderIds,
    required this.now,
    required this.onStart,
    required this.onDone,
    required this.selectedOrderId,
    required this.onSelectOrder,
  });

  final String label;
  final Color color;
  final List<_StationOrder> orders;
  final ScrollController? scrollController;
  final Set<int> syncingOrderIds;
  final Set<int> newOrderIds;
  final DateTime now;
  final Future<void> Function(_StationOrder order) onStart;
  final Future<void> Function(_StationOrder order) onDone;
  final int? selectedOrderId;
  final ValueChanged<_StationOrder> onSelectOrder;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: _StationPalette.bg),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              color: _StationPalette.surface1,
              border: Border(
                bottom: BorderSide(color: _StationPalette.borderSubtle),
              ),
            ),
            child: Row(
              children: [
                Text(
                  label,
                  style: _StationTypography.columnHeader.copyWith(color: color),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: const Border.fromBorderSide(
                      BorderSide(color: _StationPalette.borderMid),
                    ),
                  ),
                  child: Text(
                    '${orders.length}',
                    style: _StationTypography.micro.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? Center(
                    child: Text(
                      'Nothing to prepare',
                      style: _StationTypography.body.copyWith(
                        color: _StationPalette.textSecondary,
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(14),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _AnimatedOrderEntry(
                        key: ValueKey('${label}_${order.id}'),
                        highlighted: newOrderIds.contains(order.id),
                        child: _OrderCard(
                          order: order,
                          now: now,
                          syncing: syncingOrderIds.contains(order.id),
                          selected: false,
                          onSelect: () {},
                          onStart: order.status == _StationStatus.pending
                              ? () => onStart(order)
                              : null,
                          onDone: order.status == _StationStatus.inProgress
                              ? () => onDone(order)
                              : null,
                        ),
                      );
                    },
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemCount: orders.length,
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.now,
    required this.syncing,
    required this.selected,
    required this.onSelect,
    required this.onStart,
    required this.onDone,
  });

  final _StationOrder order;
  final DateTime now;
  final bool syncing;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback? onStart;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final delayed = order.isDelayed(now);
    final timerText = _formatElapsed(order.statusSince, now);
    final timerColor = delayed
        ? _StationPalette.red
        : _StationPalette.textSecondary;
    final timerBackground = delayed
        ? _StationPalette.redBg
        : _StationPalette.surface3;
    final borderColor = delayed
        ? _StationPalette.red.withValues(alpha: 0.7)
        : _StationPalette.borderSubtle;
    final mainItem = order.mainItemLabel;
    final extraCount = order.extraItemCount;
    final placedTime = _formatPlacedTime(order.createdAt);
    final elapsedText = _formatRelativeTime(order.createdAt, now);
    final noteIsPriority = order.hasImportantPrepNote;
    final actionLabel = switch (order.status) {
      _StationStatus.pending => 'START',
      _StationStatus.inProgress => 'MARK READY',
      _StationStatus.ready => 'WAITING PICKUP',
      _StationStatus.completed => 'DONE',
    };
    final actionColor = switch (order.status) {
      _StationStatus.pending => _StationPalette.blue,
      _StationStatus.inProgress => _StationPalette.green,
      _StationStatus.ready => _StationPalette.surface3,
      _StationStatus.completed => _StationPalette.surface3,
    };
    final actionTextColor = switch (order.status) {
      _StationStatus.pending => _StationPalette.textPrimary,
      _StationStatus.inProgress => _StationPalette.bg,
      _StationStatus.ready => _StationPalette.textSecondary,
      _StationStatus.completed => _StationPalette.textSecondary,
    };
    final canTapAction =
        order.status == _StationStatus.pending ||
        order.status == _StationStatus.inProgress;

    return Container(
      decoration: BoxDecoration(
        color: _StationPalette.surface2,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _displayOrderNumber(order.orderNumber),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _StationTypography.orderNumber.copyWith(
                        fontSize: 26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _TimerPill(
                    label: timerText,
                    textColor: timerColor,
                    backgroundColor: timerBackground,
                    borderColor: delayed
                        ? _StationPalette.red
                        : _StationPalette.borderMid,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                extraCount > 0 ? '$mainItem  +$extraCount more' : mainItem,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _StationTypography.itemName.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaBadge(label: order.type),
                  _MetaBadge(label: placedTime),
                  _MetaBadge(label: elapsedText),
                  if (order.source.isNotEmpty) _MetaBadge(label: order.source),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                order.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _StationTypography.body.copyWith(
                  color: _StationPalette.textSecondary,
                  fontSize: 12.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (order.customerPhone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  order.customerPhone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _StationTypography.mono.copyWith(
                    color: _StationPalette.textHint,
                    fontSize: 11.4,
                  ),
                ),
              ],
              if (order.hasCustomerNote) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                  decoration: BoxDecoration(
                    color: noteIsPriority
                        ? _StationPalette.redBg
                        : _StationPalette.amberBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: noteIsPriority
                          ? _StationPalette.red.withValues(alpha: 0.65)
                          : _StationPalette.borderMid,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        noteIsPriority
                            ? 'IMPORTANT PREP NOTE'
                            : 'CUSTOMER NOTE',
                        style: _StationTypography.micro.copyWith(
                          color: noteIsPriority
                              ? _StationPalette.red
                              : _StationPalette.amber,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Customer Note: ${order.customerNotes}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _StationTypography.body.copyWith(
                          color: noteIsPriority
                              ? _StationPalette.textPrimary
                              : _StationPalette.amber,
                          fontSize: 12.4,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: FilledButton(
                  onPressed: syncing
                      ? null
                      : canTapAction
                      ? (onStart ?? onDone)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: actionColor,
                    foregroundColor: actionTextColor,
                    disabledBackgroundColor: actionColor.withValues(alpha: 0.5),
                    disabledForegroundColor: actionTextColor.withValues(
                      alpha: 0.95,
                    ),
                  ),
                  child: syncing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              actionTextColor,
                            ),
                          ),
                        )
                      : Text(
                          actionLabel,
                          style: _StationTypography.buttonLabel.copyWith(
                            color: actionTextColor,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _displayOrderNumber(String value) {
    if (value.startsWith('#')) {
      return value;
    }
    if (value.startsWith('VC') && value.length >= 3) {
      return '#${value.substring(value.length - 3)}';
    }
    return '#$value';
  }

  static String _formatElapsed(DateTime since, DateTime now) {
    final difference = now.difference(since);
    final hours = difference.inHours;
    final minutes = difference.inMinutes.remainder(60);

    if (hours <= 0) {
      return '${difference.inMinutes.clamp(0, 9999)} min';
    }

    if (minutes == 0) {
      return '$hours hr';
    }

    return '$hours hr $minutes min';
  }

  static String _formatPlacedTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour == 0
        ? 12
        : local.hour > 12
        ? local.hour - 12
        : local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final meridiem = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $meridiem';
  }

  static String _formatRelativeTime(DateTime value, DateTime now) {
    final difference = now.difference(value);
    if (difference.inMinutes < 1) {
      return 'Just now';
    }
    if (difference.inHours < 1) {
      final minutes = difference.inMinutes;
      return '$minutes min ago';
    }
    final hours = difference.inHours;
    final minutes = difference.inMinutes.remainder(60);
    if (minutes == 0) {
      return '$hours hr ago';
    }
    return '$hours hr $minutes min ago';
  }
}

// ignore: unused_element
class _ItemLine extends StatelessWidget {
  const _ItemLine({required this.item});

  final BaristaItem item;

  @override
  Widget build(BuildContext context) {
    final modifier = _modifierFor(item);
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '${item.quantity} × ',
            style: _StationTypography.mono.copyWith(
              color: _StationPalette.textHint,
            ),
          ),
          TextSpan(text: item.name, style: _StationTypography.itemName),
          if (modifier.isNotEmpty)
            TextSpan(
              text: '  $modifier',
              style: _StationTypography.itemModifier,
            ),
        ],
      ),
    );
  }

  static String _modifierFor(BaristaItem item) {
    if (item.modifications.isNotEmpty) {
      return item.modifications.join(', ');
    }
    return item.notes.trim();
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _StationPalette.surface3,
        borderRadius: BorderRadius.circular(999),
        border: const Border.fromBorderSide(
          BorderSide(color: _StationPalette.borderMid),
        ),
      ),
      child: Text(
        type.toUpperCase(),
        style: _StationTypography.micro.copyWith(
          color: _StationPalette.textSecondary,
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _StationPalette.surface3,
        borderRadius: BorderRadius.circular(999),
        border: const Border.fromBorderSide(
          BorderSide(color: _StationPalette.borderMid),
        ),
      ),
      child: Text(
        label,
        style: _StationTypography.micro.copyWith(
          color: _StationPalette.textSecondary,
        ),
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({
    required this.label,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String label;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: _StationTypography.micro.copyWith(color: textColor),
      ),
    );
  }
}

class _ShiftHistoryView extends StatelessWidget {
  const _ShiftHistoryView({
    required this.entries,
    required this.queryController,
    required this.currentFilter,
    required this.scrollController,
    required this.onFilterSelected,
    required this.onExport,
  });

  final List<_HistoryEntry> entries;
  final TextEditingController queryController;
  final _HistoryFilter currentFilter;
  final ScrollController scrollController;
  final ValueChanged<_HistoryFilter> onFilterSelected;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
          decoration: const BoxDecoration(
            color: _StationPalette.surface1,
            border: Border(
              bottom: BorderSide(color: _StationPalette.borderSubtle),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 250,
                child: TextField(
                  controller: queryController,
                  style: _StationTypography.mono.copyWith(
                    color: _StationPalette.textPrimary,
                  ),
                  decoration: _stationInputDecoration(
                    hintText: 'Search order #...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 16,
                      color: _StationPalette.textHint,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              for (final filter in _HistoryFilter.values) ...[
                _FilterPill(
                  label: filter.label,
                  active: filter == currentFilter,
                  onTap: () => onFilterSelected(filter),
                ),
                const SizedBox(width: 8),
              ],
              const Spacer(),
              OutlinedButton.icon(
                onPressed: onExport,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _StationPalette.textSecondary,
                  side: const BorderSide(color: _StationPalette.borderMid),
                  minimumSize: const Size(132, 40),
                ),
                icon: const Icon(Icons.file_download_outlined, size: 16),
                label: Text(
                  'EXPORT CSV',
                  style: _StationTypography.buttonLabel.copyWith(
                    color: _StationPalette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: const BoxDecoration(
            color: _StationPalette.surface1,
            border: Border(
              bottom: BorderSide(color: _StationPalette.borderSubtle),
            ),
          ),
          child: Row(
            children: const [
              _HeaderCell(flex: 2, label: 'ORDER'),
              _HeaderCell(flex: 2, label: 'TYPE'),
              _HeaderCell(flex: 4, label: 'ITEMS'),
              _HeaderCell(flex: 2, label: 'READY AT'),
              _HeaderCell(flex: 2, label: 'DURATION'),
              _HeaderCell(flex: 2, label: 'STATUS'),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? Center(
                  child: Text(
                    'No activity yet',
                    style: _StationTypography.body.copyWith(
                      color: _StationPalette.textSecondary,
                    ),
                  ),
                )
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(18),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _HistoryRow(entry: entry);
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemCount: entries.length,
                ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry});

  final _HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final durationMinutes = entry.duration.inMinutes;
    final durationColor = durationMinutes <= 5
        ? _StationPalette.green
        : durationMinutes <= 10
        ? _StationPalette.amber
        : _StationPalette.red;
    final statusColor = entry.delayed
        ? _StationPalette.red
        : _StationPalette.green;
    final statusBackground = entry.delayed
        ? _StationPalette.redBg
        : _StationPalette.greenBg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: _StationPalette.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _StationPalette.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              entry.orderNumber,
              style: _StationTypography.historyOrder,
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _TypeTag(type: entry.type),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              entry.itemsLabel,
              style: _StationTypography.body.copyWith(
                fontSize: 12,
                color: _StationPalette.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatCompletedAt(entry.completedAt),
              style: _StationTypography.mono.copyWith(
                color: _StationPalette.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${durationMinutes}m',
              style: _StationTypography.mono.copyWith(color: durationColor),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(999),
                  border: const Border.fromBorderSide(
                    BorderSide(color: _StationPalette.borderMid),
                  ),
                ),
                child: Text(
                  entry.delayed ? 'DELAYED' : 'DONE',
                  style: _StationTypography.micro.copyWith(color: statusColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatCompletedAt(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

// ignore: unused_element
class _StationNotesView extends StatelessWidget {
  const _StationNotesView({
    required this.notes,
    required this.selectedIndex,
    required this.listScrollController,
    required this.detailScrollController,
    required this.onSelect,
    required this.onCreateNote,
  });

  final List<_StationNote> notes;
  final int selectedIndex;
  final ScrollController listScrollController;
  final ScrollController detailScrollController;
  final ValueChanged<int> onSelect;
  final Future<void> Function() onCreateNote;

  @override
  Widget build(BuildContext context) {
    final selectedNote = notes[selectedIndex];

    return Row(
      children: [
        Container(
          width: 260,
          decoration: const BoxDecoration(
            color: _StationPalette.surface1,
            border: Border(
              right: BorderSide(color: _StationPalette.borderSubtle),
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView.separated(
                  controller: listScrollController,
                  padding: const EdgeInsets.all(14),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final selected = index == selectedIndex;
                    return _NoteListTile(
                      note: note,
                      selected: selected,
                      onTap: () => onSelect(index),
                    );
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemCount: notes.length,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: onCreateNote,
                    style: TextButton.styleFrom(
                      backgroundColor: _StationPalette.amberBg,
                      foregroundColor: _StationPalette.amber,
                    ),
                    child: Text(
                      '＋ NEW NOTE',
                      style: _StationTypography.buttonLabel.copyWith(
                        color: _StationPalette.amber,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedNote.title,
                        style: _StationTypography.notesHeader,
                      ),
                    ),
                    _NoteTagPill(tag: selectedNote.tag),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView.separated(
                    controller: detailScrollController,
                    itemBuilder: (context, index) {
                      return _NoteBlockView(block: selectedNote.blocks[index]);
                    },
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemCount: selectedNote.blocks.length,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ignore: unused_element
class _NoteListTile extends StatelessWidget {
  const _NoteListTile({
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final _StationNote note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _StationPalette.surface2 : _StationPalette.surface1,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _StationPalette.amber
                : _StationPalette.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _StationTypography.body.copyWith(
                color: _StationPalette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              note.blocks.first.content,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _StationTypography.body.copyWith(
                fontSize: 12,
                color: _StationPalette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            _NoteTagPill(tag: note.tag),
          ],
        ),
      ),
    );
  }
}

// ignore: unused_element
class _NoteBlockView extends StatelessWidget {
  const _NoteBlockView({required this.block});

  final _NoteBlock block;

  @override
  Widget build(BuildContext context) {
    final config = switch (block.kind) {
      _NoteBlockKind.alert => (
        color: _StationPalette.red,
        background: _StationPalette.redBg,
        icon: Icons.warning_amber_rounded,
      ),
      _NoteBlockKind.warn => (
        color: _StationPalette.amber,
        background: _StationPalette.amberBg,
        icon: Icons.info_outline_rounded,
      ),
      _NoteBlockKind.info => (
        color: _StationPalette.textSecondary,
        background: _StationPalette.surface2,
        icon: Icons.notes_rounded,
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: config.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _StationPalette.borderMid),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(config.icon, size: 18, color: config.color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.label,
                  style: _StationTypography.micro.copyWith(
                    color: _StationPalette.textHint,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  block.content,
                  style: _StationTypography.body.copyWith(
                    fontSize: 13,
                    color: block.kind == _NoteBlockKind.info
                        ? _StationPalette.textSecondary
                        : config.color,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _SelectedOrderDetailsView extends StatelessWidget {
  const _SelectedOrderDetailsView({
    required this.order,
    required this.now,
    required this.scrollController,
  });

  final _StationOrder? order;
  final DateTime now;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    if (order == null) {
      return Center(
        child: Text(
          'Select an order from the board to view details.',
          style: _StationTypography.body.copyWith(
            color: _StationPalette.textSecondary,
          ),
        ),
      );
    }

    final selected = order!;
    final delayed = selected.isDelayed(now);
    final noteIsPriority = selected.hasImportantPrepNote;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'SELECTED ORDER',
          style: _StationTypography.micro.copyWith(
            color: _StationPalette.amber,
          ),
        ),
        const SizedBox(height: 8),
        Text(selected.orderNumber, style: _StationTypography.orderNumber),
        const SizedBox(height: 18),
        _SelectedOrderInfoRow(
          label: 'Time Placed',
          value: _OrderCard._formatPlacedTime(selected.createdAt),
        ),
        _SelectedOrderInfoRow(
          label: 'Elapsed Time',
          value: _OrderCard._formatRelativeTime(selected.createdAt, now),
          valueColor: delayed
              ? _StationPalette.red
              : _StationPalette.textPrimary,
        ),
        _SelectedOrderInfoRow(label: 'Customer', value: selected.customerName),
        _SelectedOrderInfoRow(
          label: 'Customer Type',
          value: selected.source.isNotEmpty ? selected.source : 'Walk-in',
        ),
        _SelectedOrderInfoRow(label: 'Fulfillment', value: selected.type),
        if (selected.customerPhone.isNotEmpty)
          _SelectedOrderInfoRow(label: 'Phone', value: selected.customerPhone),
        const SizedBox(height: 20),
        const Divider(color: _StationPalette.borderSubtle, height: 1),
        const SizedBox(height: 20),
        Text('ITEMS', style: _StationTypography.columnHeader),
        const SizedBox(height: 12),
        ...selected.items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectedOrderItemRow(item: item),
          ),
        ),
        if (selected.hasCustomerNote) ...[
          const SizedBox(height: 10),
          const Divider(color: _StationPalette.borderSubtle, height: 1),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              color: noteIsPriority
                  ? _StationPalette.redBg
                  : _StationPalette.amberBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: noteIsPriority
                    ? _StationPalette.red.withValues(alpha: 0.65)
                    : _StationPalette.borderMid,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  noteIsPriority ? 'IMPORTANT PREP NOTE' : 'CUSTOMER NOTE',
                  style: _StationTypography.micro.copyWith(
                    color: noteIsPriority
                        ? _StationPalette.red
                        : _StationPalette.amber,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  selected.customerNotes,
                  style: _StationTypography.body.copyWith(
                    color: noteIsPriority
                        ? _StationPalette.textPrimary
                        : _StationPalette.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectedOrderInfoRow extends StatelessWidget {
  const _SelectedOrderInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: _StationTypography.micro.copyWith(
                color: _StationPalette.textHint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: _StationTypography.body.copyWith(
                color: valueColor ?? _StationPalette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedOrderItemRow extends StatelessWidget {
  const _SelectedOrderItemRow({required this.item});

  final BaristaItem item;

  @override
  Widget build(BuildContext context) {
    final modifier = _ItemLine._modifierFor(item);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _StationPalette.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _StationPalette.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '${item.quantity}x',
              style: _StationTypography.mono.copyWith(
                color: _StationPalette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: _StationTypography.itemName),
                if (modifier.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    modifier,
                    style: _StationTypography.body.copyWith(
                      color: _StationPalette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedOrderEntry extends StatefulWidget {
  const _AnimatedOrderEntry({
    super.key,
    required this.highlighted,
    required this.child,
  });

  final bool highlighted;
  final Widget child;

  @override
  State<_AnimatedOrderEntry> createState() => _AnimatedOrderEntryState();
}

class _AnimatedOrderEntryState extends State<_AnimatedOrderEntry> {
  late bool _visible;

  @override
  void initState() {
    super.initState();
    _visible = !widget.highlighted;
    if (widget.highlighted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _visible = true;
          });
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedOrderEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.highlighted && widget.highlighted) {
      setState(() {
        _visible = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _visible = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      offset: _visible ? Offset.zero : const Offset(0, -0.08),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        opacity: _visible ? 1 : 0,
        child: widget.child,
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _StationPalette.amberBg : _StationPalette.surface2,
          borderRadius: BorderRadius.circular(999),
          border: const Border.fromBorderSide(
            BorderSide(color: _StationPalette.borderMid),
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: _StationTypography.micro.copyWith(
            color: active
                ? _StationPalette.amber
                : _StationPalette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({required this.flex, required this.label});

  final int flex;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        style: _StationTypography.micro.copyWith(
          color: _StationPalette.textHint,
        ),
      ),
    );
  }
}

// ignore: unused_element
class _NoteTagPill extends StatelessWidget {
  const _NoteTagPill({required this.tag});

  final _NoteTag tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tag.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: const Border.fromBorderSide(
          BorderSide(color: _StationPalette.borderMid),
        ),
      ),
      child: Text(
        tag.label,
        style: _StationTypography.micro.copyWith(color: tag.color),
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(color: _StationPalette.borderSubtle),
      ),
    );
  }
}

InputDecoration _stationInputDecoration({
  required String hintText,
  Widget? prefixIcon,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: _StationTypography.mono.copyWith(
      color: _StationPalette.textHint,
    ),
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: _StationPalette.surface2,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _StationPalette.borderMid),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _StationPalette.amber),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _StationPalette.borderMid),
    ),
  );
}

class _StationPalette {
  static const Color bg = Color(0xFF0F0D0B);
  static const Color surface1 = Color(0xFF181410);
  static const Color surface2 = Color(0xFF211C16);
  static const Color surface3 = Color(0xFF2A2319);

  static const Color amber = Color(0xFFF5A623);
  static const Color amberBg = Color(0x1AF5A623);
  static const Color blue = Color(0xFF4B9CF5);
  static const Color blueBg = Color(0x1A4B9CF5);
  static const Color green = Color(0xFF3ECF6E);
  static const Color greenBg = Color(0x143ECF6E);
  static const Color red = Color(0xFFF05050);
  static const Color redBg = Color(0x1AF05050);
  static const Color purple = Color(0xFFA78BFA);

  static const Color textPrimary = Color(0xFFF2EDE6);
  static const Color textSecondary = Color(0xFF9C9082);
  static const Color textHint = Color(0xFF5A5248);
  static const Color borderSubtle = Color(0x0FFFFFFF);
  static const Color borderMid = Color(0x1EFFFFFF);
}

class _StationTypography {
  static TextStyle get brand =>
      GoogleFonts.bebasNeue(fontSize: 24, letterSpacing: 3, height: 1);

  static TextStyle get clock => GoogleFonts.ibmPlexMono(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get orderNumber => GoogleFonts.bebasNeue(
    fontSize: 30,
    letterSpacing: 1,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get tabLabel =>
      GoogleFonts.bebasNeue(fontSize: 15, letterSpacing: 2);

  static TextStyle get columnHeader =>
      GoogleFonts.bebasNeue(fontSize: 16, letterSpacing: 2);

  static TextStyle get buttonLabel =>
      GoogleFonts.bebasNeue(fontSize: 15, letterSpacing: 2);

  static TextStyle get body => GoogleFonts.figtree(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get itemName => GoogleFonts.figtree(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get itemModifier => GoogleFonts.figtree(
    fontSize: 13,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w500,
    color: _StationPalette.textHint,
  );

  // ignore: unused_element
  static TextStyle get noteText => GoogleFonts.figtree(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static TextStyle get mono =>
      GoogleFonts.ibmPlexMono(fontSize: 11, fontWeight: FontWeight.w500);

  static TextStyle get micro => GoogleFonts.ibmPlexMono(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
  );

  static TextStyle get statValue => GoogleFonts.ibmPlexMono(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get historyOrder => GoogleFonts.bebasNeue(
    fontSize: 20,
    letterSpacing: 1,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get sectionTitle => GoogleFonts.figtree(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get notesHeader => GoogleFonts.figtree(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: _StationPalette.textPrimary,
  );

  static TextStyle get userAvatar => GoogleFonts.ibmPlexMono(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: _StationPalette.amber,
  );
}
