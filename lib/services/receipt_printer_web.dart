// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:html' as html;

import '../models/admin_order.dart';

const _printHostId = 'valco-receipt-print-host';
const _printStyleId = 'valco-receipt-print-style';
const _printingBodyClass = 'valco-receipt-printing';

Future<void> printReceipt(AdminOrder order) async {
  final document = html.document;
  final body = document.body;

  if (body == null) {
    throw StateError('Unable to access the page body for receipt printing.');
  }

  _ensurePrintStyle(document);

  final existingHost = document.getElementById(_printHostId);
  existingHost?.remove();

  final host = html.DivElement()
    ..id = _printHostId
    ..setInnerHtml(
      _buildReceiptMarkup(order),
      validator: html.NodeValidatorBuilder.common(),
    );

  body.append(host);
  body.classes.add(_printingBodyClass);

  StreamSubscription<html.Event>? afterPrintSubscription;
  Timer? cleanupTimer;
  final completer = Completer<void>();
  void cleanup() {
    afterPrintSubscription?.cancel();
    cleanupTimer?.cancel();
    body.classes.remove(_printingBodyClass);
    host.remove();
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  final afterPrintController = StreamController<html.Event>();
  void handleAfterPrint(html.Event event) {
    if (!afterPrintController.isClosed) {
      afterPrintController.add(event);
    }
    cleanup();
  }

  final windowTarget = html.window as dynamic;
  windowTarget.addEventListener('afterprint', handleAfterPrint);
  afterPrintSubscription = afterPrintController.stream.listen((_) {});

  cleanupTimer = Timer(const Duration(minutes: 1), cleanup);

  try {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    html.window.print();
    await completer.future;
  } catch (_) {
    cleanup();
    rethrow;
  } finally {
    windowTarget.removeEventListener('afterprint', handleAfterPrint);
    unawaited(afterPrintController.close());
  }
}

void _ensurePrintStyle(html.Document document) {
  if (document.getElementById(_printStyleId) != null) {
    return;
  }

  final style = html.StyleElement()
    ..id = _printStyleId
    ..text =
        '''
      #$_printHostId {
        position: fixed;
        left: 0;
        top: 0;
        width: 80mm;
        max-width: 80mm;
        padding: 0;
        margin: 0;
        background: #ffffff;
        color: #000000;
        pointer-events: none;
        opacity: 0;
        z-index: -1;
        font-family: "Courier New", monospace;
        font-size: 11px;
      }

      #$_printHostId * {
        box-sizing: border-box;
      }

      #$_printHostId .receipt {
        width: 80mm;
        max-width: 80mm;
        margin: 0;
        padding: 4mm;
        font-family: "Courier New", monospace;
        font-size: 11px;
        color: #000000;
        background: #ffffff;
      }

      #$_printHostId .center { text-align: center; }

      #$_printHostId .brand {
        font-family: Arial, sans-serif;
        font-size: 24px;
        font-weight: 900;
        letter-spacing: 2px;
        margin-bottom: 4px;
      }

      #$_printHostId .subtle {
        font-size: 12px;
        line-height: 1.45;
      }

      #$_printHostId .separator {
        border-top: 1px dashed #111111;
        margin: 10px 0;
      }

      #$_printHostId .title {
        text-align: center;
        font-family: Arial, sans-serif;
        font-size: 18px;
        font-weight: 800;
        letter-spacing: 2px;
      }

      #$_printHostId .meta-row,
      #$_printHostId .amount-row,
      #$_printHostId .header-row,
      #$_printHostId .item-row {
        display: flex;
        align-items: flex-start;
        justify-content: space-between;
        gap: 12px;
      }

      #$_printHostId .meta-row {
        font-size: 12px;
        margin-bottom: 4px;
      }

      #$_printHostId .meta-row span {
        color: #444444;
      }

      #$_printHostId .meta-row strong {
        text-align: right;
        font-weight: 700;
      }

      #$_printHostId .header-row {
        font-size: 12px;
        font-weight: 800;
        margin-bottom: 8px;
      }

      #$_printHostId .item-row {
        font-size: 12px;
        margin-bottom: 8px;
      }

      #$_printHostId .item-copy {
        flex: 1;
      }

      #$_printHostId .item-name {
        font-weight: 700;
        line-height: 1.4;
      }

      #$_printHostId .item-note {
        color: #555555;
        font-size: 11px;
        font-style: italic;
        margin-top: 2px;
      }

      #$_printHostId .item-total {
        white-space: nowrap;
        font-weight: 700;
      }

      #$_printHostId .amount-row {
        font-size: 12px;
        margin-bottom: 5px;
      }

      #$_printHostId .amount-row.total {
        font-size: 15px;
        font-weight: 900;
        margin-top: 2px;
      }

      #$_printHostId .notes-title {
        font-size: 12px;
        font-weight: 800;
        margin-bottom: 4px;
      }

      #$_printHostId .notes-copy {
        font-size: 12px;
        line-height: 1.45;
      }

      #$_printHostId .thank-you {
        text-align: center;
        font-family: Arial, sans-serif;
        font-size: 18px;
        font-weight: 900;
        letter-spacing: 2px;
        margin-top: 6px;
      }

      #$_printHostId .footer-copy {
        text-align: center;
        font-size: 12px;
        margin-top: 4px;
      }

      @page {
        size: 80mm auto;
        margin: 0;
      }

      @media print {
        html, body {
          margin: 0 !important;
          padding: 0 !important;
          background: #ffffff !important;
          -webkit-print-color-adjust: exact;
          print-color-adjust: exact;
        }

        body.$_printingBodyClass {
          width: 80mm !important;
          min-width: 80mm !important;
        }

        body.$_printingBodyClass > *:not(#$_printHostId) {
          display: none !important;
        }

        body.$_printingBodyClass #$_printHostId {
          position: static !important;
          left: 0 !important;
          top: 0 !important;
          width: 80mm !important;
          max-width: 80mm !important;
          min-width: 80mm !important;
          opacity: 1 !important;
          pointer-events: auto !important;
          z-index: 2147483647 !important;
          margin: 0 !important;
          padding: 0 !important;
          transform: none !important;
        }

        body.$_printingBodyClass #$_printHostId .receipt {
          width: 80mm !important;
          max-width: 80mm !important;
          min-width: 80mm !important;
          margin: 0 !important;
          padding: 4mm !important;
          transform: none !important;
        }
      }
    ''';

  final head = document.querySelector('head');
  if (head != null) {
    head.append(style);
  } else {
    document.querySelector('body')?.append(style);
  }
}

String _buildReceiptMarkup(AdminOrder order) {
  final items = order.items
      .map(
        (item) =>
            '''
          <div class="item-row">
            <div class="item-copy">
              <div class="item-name">${item.quantity} x ${_escape(item.itemName)}</div>
              ${item.notes == null || item.notes!.trim().isEmpty ? '' : '<div class="item-note">${_escape(item.notes!)}</div>'}
            </div>
            <div class="item-total">${_peso(item.lineTotal)}</div>
          </div>
        ''',
      )
      .join();
  final payment = order.payments.isNotEmpty ? order.payments.last : null;
  final createdAt = order.createdAt ?? order.orderedAt;
  final cashReceived = payment?.cashReceived;
  final changeAmount = payment?.changeAmount ?? order.paymentChangeAmount;
  final queueLine = order.queueNumber == null
      ? ''
      : '<div class="meta-row"><span>Queue</span><strong>Q${order.queueNumber}</strong></div>';
  final notesBlock = order.notes == null || order.notes!.trim().isEmpty
      ? ''
      : '''
        <div class="separator"></div>
        <div class="notes-title">Notes</div>
        <div class="notes-copy">${_escape(order.notes!)}</div>
      ''';

  return '''
    <div class="receipt">
      <div class="center brand">VALCO CAFE</div>
      <div class="center subtle">Premium service console</div>
      <div class="center subtle">${createdAt == null ? '' : _escape(_timeLabel(createdAt))}</div>
      <div class="separator"></div>
      <div class="title">OFFICIAL RECEIPT</div>
      <div class="separator"></div>

      <div class="meta-row"><span>Order</span><strong>${_escape(order.orderNumber)}</strong></div>
      $queueLine
      <div class="meta-row"><span>Customer</span><strong>${_escape(order.displayCustomerName)}</strong></div>
      <div class="meta-row"><span>Source</span><strong>${_escape(_title(order.source ?? 'cashier'))}</strong></div>
      <div class="meta-row"><span>Type</span><strong>${_escape(_title(order.fulfillmentType ?? order.orderType ?? 'dine_in'))}</strong></div>
      <div class="meta-row"><span>Status</span><strong>${_escape(_title(order.status))}</strong></div>
      <div class="meta-row"><span>Payment</span><strong>${_escape(_title(payment?.method ?? order.paymentMethod ?? 'cash'))}</strong></div>
      <div class="meta-row"><span>Reference</span><strong>${_escape(payment?.referenceNumber ?? order.paymentReference ?? '-')}</strong></div>

      <div class="separator"></div>
      <div class="header-row"><span>Item</span><span>Total</span></div>
      $items
      <div class="separator"></div>
      <div class="amount-row"><span>Subtotal</span><strong>${_peso(order.subtotal)}</strong></div>
      ${order.deliveryFee > 0 ? '<div class="amount-row"><span>Delivery Fee</span><strong>${_peso(order.deliveryFee)}</strong></div>' : ''}
      <div class="amount-row total"><span>Total</span><strong>${_peso(order.total)}</strong></div>
      ${cashReceived == null ? '' : '<div class="amount-row"><span>Cash</span><strong>${_peso(cashReceived)}</strong></div>'}
      ${changeAmount == null ? '' : '<div class="amount-row"><span>Change</span><strong>${_peso(changeAmount)}</strong></div>'}
      $notesBlock
      <div class="separator"></div>
      <div class="thank-you">THANK YOU!</div>
      <div class="footer-copy">Please come again.</div>
    </div>
  ''';
}

String _escape(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

String _peso(double amount) => 'PHP ${amount.toStringAsFixed(2)}';

String _title(String value) {
  if (value.isEmpty) return '-';
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _timeLabel(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour == 0
      ? 12
      : local.hour > 12
      ? local.hour - 12
      : local.hour;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour >= 12 ? 'PM' : 'AM';
  return '${local.month}/${local.day}/${local.year} $hour:$minute $meridiem';
}
