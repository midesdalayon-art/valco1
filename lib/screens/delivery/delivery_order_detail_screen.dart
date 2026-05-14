import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/delivery_order.dart';
import '../../state/auth_controller.dart';
import '../../widgets/delivery/delivery_action_buttons.dart';
import '../../widgets/delivery/delivery_status_badge.dart';
import '../../widgets/delivery/delivery_status_timeline.dart';
import 'delivery_ui.dart';

class DeliveryOrderDetailScreen extends StatefulWidget {
  const DeliveryOrderDetailScreen({
    super.key,
    required this.authController,
    required this.orderId,
  });

  final AuthController authController;
  final int orderId;

  @override
  State<DeliveryOrderDetailScreen> createState() =>
      _DeliveryOrderDetailScreenState();
}

class _DeliveryOrderDetailScreenState extends State<DeliveryOrderDetailScreen> {
  DeliveryOrder? _order;
  String? _error;
  bool _isLoading = true;
  bool _isSubmitting = false;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final token = widget.authController.token;
    if (token == null || token.isEmpty) return;

    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      debugPrint('Opening delivery order: ${widget.orderId}');
      final order = await widget.authController.apiService
          .fetchDeliveryOrderDetails(token: token, orderId: widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _performAction(Future<DeliveryOrder> Function() action) async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final order = await action();
      if (!mounted) return;
      setState(() {
        _order = order;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      if (message == 'This delivery was already taken.') {
        await _load(silent: true);
        if (!mounted) return;
        Navigator.of(context).pop('accept_conflict');
        return;
      }
      setState(() {
        _error = message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _openNotesDialog() async {
    final order = _order;
    final token = widget.authController.token;
    if (order == null || token == null || token.isEmpty) return;

    final controller = TextEditingController(text: order.deliveryNotes ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delivery Notes'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Add drop-off notes, address updates, or rider remarks.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (result == null || result.isEmpty) return;

    await _performAction(
      () => widget.authController.apiService.saveDeliveryNotes(
        token: token,
        orderId: order.id,
        deliveryNotes: result,
      ),
    );
  }

  Future<void> _openDeliveredDialog() async {
    final order = _order;
    final token = widget.authController.token;
    if (order == null || token == null || token.isEmpty) return;

    final result = await showDialog<_CompleteDeliveryFormResult>(
      context: context,
      builder: (context) => const _CompleteDeliveryDialog(),
    );

    if (result == null) return;

    await _performAction(
      () => widget.authController.apiService.markDeliveryDelivered(
        token: token,
        orderId: order.id,
        proofPhoto: result.proofPhoto,
        deliveryNotes: order.deliveryNotes,
        proofNote: result.proofNote,
        receiverName: result.receiverName,
      ),
    );

    if (!mounted) return;
    if (_order?.deliveryStatus == 'delivered') {
      Navigator.of(context).pop('delivered');
    }
  }

  Future<void> _launchPhone() => _launchUri('tel:${_order?.customerPhone ?? ''}');

  Future<void> _launchSms() => _launchUri('sms:${_order?.customerPhone ?? ''}');

  Future<void> _launchMaps() async {
    final address = _order?.deliveryAddress ?? '';
    if (address.isEmpty) return;
    final url =
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}';
    await _launchUri(url);
  }

  Future<void> _copyAddress() async {
    final address = _order?.deliveryAddress ?? '';
    if (address.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: address));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Delivery address copied.')),
    );
  }

  Future<void> _launchUri(String raw) async {
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Scaffold(
      backgroundColor: DeliveryUi.background,
      appBar: AppBar(
        title: Text(order?.orderNumber ?? 'Delivery Order'),
        backgroundColor: DeliveryUi.background,
        foregroundColor: DeliveryUi.textPrimary,
      ),
      body: _isLoading && order == null
          ? const Center(child: CircularProgressIndicator())
          : order == null
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: DeliveryUi.panelAlt,
                    borderRadius: DeliveryUi.radiusLg,
                    border: Border.all(color: DeliveryUi.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isLoading ? 'Loading delivery' : 'Delivery unavailable',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: DeliveryUi.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error ?? 'Unable to load this delivery.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: DeliveryUi.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _isLoading ? null : _load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: DeliveryUi.panelAlt,
                      borderRadius: DeliveryUi.radiusLg,
                      border: Border.all(color: DeliveryUi.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.customerName,
                                    style: const TextStyle(
                                      color: DeliveryUi.textPrimary,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    order.deliveryAddress ?? 'No address provided',
                                    style: const TextStyle(
                                      color: DeliveryUi.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            DeliveryStatusBadge(status: order.deliveryStatus),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _QuickAction(
                              icon: Icons.call_outlined,
                              label: 'Call',
                              onTap: _launchPhone,
                            ),
                            _QuickAction(
                              icon: Icons.sms_outlined,
                              label: 'Message',
                              onTap: _launchSms,
                            ),
                            _QuickAction(
                              icon: Icons.map_outlined,
                              label: 'Open Maps',
                              onTap: _launchMaps,
                            ),
                            _QuickAction(
                              icon: Icons.copy_outlined,
                              label: 'Copy Address',
                              onTap: _copyAddress,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: DeliveryUi.danger),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Status Timeline',
                    child: DeliveryStatusTimeline(timeline: order.timeline),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Update Actions',
                    child: DeliveryActionButtons(
                      order: order,
                      isBusy: _isSubmitting,
                      onAccept: () async {
                        final navigator = Navigator.of(context);
                        await _performAction(
                          () => widget.authController.apiService.acceptDeliveryOrder(
                            token: widget.authController.token!,
                            orderId: order.id,
                          ),
                        );
                        if (!mounted) return;
                        if (_order?.deliveryStatus == 'accepted') {
                          navigator.pop('accepted');
                        }
                      },
                      onPickedUp: () => _performAction(
                        () => widget.authController.apiService.markDeliveryPickedUp(
                          token: widget.authController.token!,
                          orderId: order.id,
                        ),
                      ),
                      onOnTheWay: () => _performAction(
                        () => widget.authController.apiService.markDeliveryOnTheWay(
                          token: widget.authController.token!,
                          orderId: order.id,
                        ),
                      ),
                      onDelivered: _openDeliveredDialog,
                      onAddNotes: _openNotesDialog,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Order Details',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailRow(label: 'Order Number', value: order.orderNumber),
                        _DetailRow(
                          label: 'Payment',
                          value:
                              '${order.paymentMethod ?? 'Unknown'} • ${order.paymentStatus ?? 'Unknown'}',
                        ),
                        _DetailRow(
                          label: 'Delivery Fee',
                          value: 'PHP ${order.deliveryFee.toStringAsFixed(2)}',
                        ),
                        _DetailRow(
                          label: 'Order Total',
                          value: 'PHP ${order.orderTotal.toStringAsFixed(2)}',
                        ),
                        if ((order.specialDeliveryNotes ?? '').isNotEmpty)
                          _DetailRow(
                            label: 'Special Delivery Notes',
                            value: order.specialDeliveryNotes!,
                          ),
                        if ((order.deliveryNotes ?? '').isNotEmpty)
                          _DetailRow(
                            label: 'Delivery Notes',
                            value: order.deliveryNotes!,
                          ),
                        if ((order.orderNotes ?? '').isNotEmpty)
                          _DetailRow(
                            label: 'Order Notes',
                            value: order.orderNotes!,
                          ),
                        if (order.proofOfDelivery?.receiverName?.isNotEmpty == true)
                          _DetailRow(
                            label: 'Receiver',
                            value: order.proofOfDelivery!.receiverName!,
                          ),
                        if (order.proofOfDelivery?.note?.isNotEmpty == true)
                          _DetailRow(
                            label: 'Proof Note',
                            value: order.proofOfDelivery!.note!,
                          ),
                      ],
                    ),
                  ),
                  if ((order.proofOfDelivery?.photoUrl ?? '').isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Proof of Delivery',
                      child: ClipRRect(
                        borderRadius: DeliveryUi.radiusMd,
                        child: Image.network(
                          order.proofOfDelivery!.photoUrl!,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            height: 160,
                            alignment: Alignment.center,
                            color: DeliveryUi.panel,
                            child: const Text(
                              'Proof photo unavailable',
                              style: TextStyle(color: DeliveryUi.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Items',
                    child: Column(
                      children: order.items
                          .map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: DeliveryUi.panel,
                                  borderRadius: DeliveryUi.radiusMd,
                                  border: Border.all(color: DeliveryUi.border),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.itemName,
                                            style: const TextStyle(
                                              color: DeliveryUi.textPrimary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if ((item.notes ?? '').isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              item.notes!,
                                              style: const TextStyle(
                                                color: DeliveryUi.textMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '${item.quantity} x PHP ${item.unitPrice.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: DeliveryUi.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _CompleteDeliveryFormResult {
  const _CompleteDeliveryFormResult({
    required this.receiverName,
    required this.proofPhoto,
    this.proofNote,
  });

  final String receiverName;
  final PlatformFile proofPhoto;
  final String? proofNote;
}

class _CompleteDeliveryDialog extends StatefulWidget {
  const _CompleteDeliveryDialog();

  @override
  State<_CompleteDeliveryDialog> createState() => _CompleteDeliveryDialogState();
}

class _CompleteDeliveryDialogState extends State<_CompleteDeliveryDialog> {
  final TextEditingController _receiverController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  PlatformFile? _proofPhoto;
  String? _error;
  bool _picking = false;

  @override
  void dispose() {
    _receiverController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _receiverController.text.trim().isNotEmpty && _proofPhoto != null;

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _error = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        withData: true,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );

      final file = result?.files.single;
      if (file == null) return;

      if (file.size > 5 * 1024 * 1024) {
        setState(() {
          _error = 'Proof photo must be 5MB or smaller.';
        });
        return;
      }

      if (file.bytes == null) {
        setState(() {
          _error = 'Selected proof photo could not be read.';
        });
        return;
      }

      setState(() {
        _proofPhoto = file;
      });
    } finally {
      if (mounted) {
        setState(() {
          _picking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoBytes = _proofPhoto?.bytes;

    return AlertDialog(
      title: const Text('Complete Delivery'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _receiverController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Receiver Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Proof or handoff note',
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _picking ? null : _pickPhoto,
                    icon: const Icon(Icons.upload_outlined),
                    label: const Text('Add Proof Image'),
                  ),
                  if (_proofPhoto != null)
                    TextButton(
                      onPressed: _picking ? null : _pickPhoto,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('Replace Image'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Accepted formats: JPG, JPEG, PNG, WEBP. Max size 5MB.',
                style: TextStyle(color: DeliveryUi.textMuted, height: 1.35),
              ),
              if (_proofPhoto != null && photoBytes != null) ...[
                const SizedBox(height: 14),
                Text(
                  _proofPhoto!.name,
                  style: const TextStyle(
                    color: DeliveryUi.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: DeliveryUi.radiusMd,
                  child: Image.memory(
                    photoBytes,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: DeliveryUi.danger),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: !_canSubmit
              ? null
              : () => Navigator.of(context).pop(
                    _CompleteDeliveryFormResult(
                      receiverName: _receiverController.text.trim(),
                      proofNote: _noteController.text.trim().isEmpty
                          ? null
                          : _noteController.text.trim(),
                      proofPhoto: _proofPhoto!,
                    ),
                  ),
          child: const Text('Mark Delivered'),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: DeliveryUi.accentSoft,
        side: const BorderSide(color: DeliveryUi.border),
        shape: RoundedRectangleBorder(borderRadius: DeliveryUi.radiusMd),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: DeliveryUi.panelAlt,
        borderRadius: DeliveryUi.radiusLg,
        border: Border.all(color: DeliveryUi.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: DeliveryUi.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(color: DeliveryUi.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: DeliveryUi.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
