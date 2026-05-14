// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:html' as html;

import '../models/cashier_shift_data.dart';

const _printHostId = 'valco-shift-report-print-host';
const _printStyleId = 'valco-shift-report-print-style';
const _printingBodyClass = 'valco-shift-report-printing';

Future<void> printShiftReport(CashierShiftData data) async {
  final document = html.document;
  final body = document.querySelector('body');

  if (body == null) {
    throw StateError(
      'Unable to access the page body for shift report printing.',
    );
  }

  _ensurePrintStyle(document);

  document.getElementById(_printHostId)?.remove();

  final host = html.DivElement()
    ..id = _printHostId
    ..setInnerHtml(
      _buildShiftReportMarkup(data),
      validator: html.NodeValidatorBuilder.common(),
    );

  body.append(host);
  body.classes.add(_printingBodyClass);

  StreamSubscription<html.Event>? afterPrintSubscription;
  Timer? cleanupTimer;
  final completer = Completer<void>();
  final windowTarget = html.window as dynamic;
  final afterPrintController = StreamController<html.Event>();

  void cleanup() {
    afterPrintSubscription?.cancel();
    cleanupTimer?.cancel();
    body.classes.remove(_printingBodyClass);
    host.remove();
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  void handleAfterPrint(html.Event event) {
    if (!afterPrintController.isClosed) {
      afterPrintController.add(event);
    }
    cleanup();
  }

  windowTarget.addEventListener('afterprint', handleAfterPrint);
  afterPrintSubscription = afterPrintController.stream.listen((_) {});
  cleanupTimer = Timer(const Duration(minutes: 1), cleanup);

  try {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    html.window.print();
    await completer.future;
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
        width: 210mm;
        padding: 0;
        margin: 0;
        background: #ffffff;
        color: #111111;
        pointer-events: none;
        opacity: 0;
        z-index: -1;
        font-family: Arial, sans-serif;
      }

      #$_printHostId * {
        box-sizing: border-box;
      }

      #$_printHostId .report {
        width: 190mm;
        margin: 0;
        padding: 12mm;
        background: #ffffff;
        color: #111111;
      }

      #$_printHostId .title {
        font-size: 24px;
        font-weight: 900;
        margin-bottom: 4px;
      }

      #$_printHostId .subtitle {
        font-size: 13px;
        color: #555555;
        margin-bottom: 18px;
      }

      #$_printHostId .summary-grid {
        display: grid;
        grid-template-columns: repeat(4, minmax(0, 1fr));
        gap: 12px;
        margin-bottom: 20px;
      }

      #$_printHostId .summary-card {
        border: 1px solid #d4d4d4;
        padding: 12px;
      }

      #$_printHostId .summary-label {
        font-size: 12px;
        color: #666666;
        margin-bottom: 6px;
      }

      #$_printHostId .summary-value {
        font-size: 20px;
        font-weight: 800;
      }

      #$_printHostId .section {
        margin-bottom: 20px;
      }

      #$_printHostId .section-title {
        font-size: 15px;
        font-weight: 800;
        margin-bottom: 10px;
      }

      #$_printHostId .info-row,
      #$_printHostId .payment-row,
      #$_printHostId .transaction-row {
        display: flex;
        justify-content: space-between;
        gap: 12px;
        padding: 6px 0;
        border-bottom: 1px solid #ececec;
      }

      #$_printHostId .info-label,
      #$_printHostId .payment-label {
        color: #666666;
      }

      #$_printHostId .payment-total {
        font-weight: 800;
        margin-top: 10px;
      }

      @page {
        size: auto;
        margin: 12mm;
      }

      @media print {
        html, body {
          margin: 0 !important;
          padding: 0 !important;
          background: #ffffff !important;
        }

        body.$_printingBodyClass > *:not(#$_printHostId) {
          display: none !important;
        }

        body.$_printingBodyClass #$_printHostId {
          position: static !important;
          opacity: 1 !important;
          pointer-events: auto !important;
          z-index: 2147483647 !important;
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

String _buildShiftReportMarkup(CashierShiftData data) {
  final cash = _paymentTotal(data, 'cash');
  final card = _paymentTotal(data, 'card');
  final wallet = _paymentTotal(data, 'e_wallet');
  final nonCash = card + wallet;

  final paymentRows = [('Cash', cash), ('Card', card), ('E-Wallet', wallet)]
      .map(
        (row) =>
            '''
        <div class="payment-row">
          <span class="payment-label">${row.$1}</span>
          <strong>${_peso(row.$2)}</strong>
        </div>
      ''',
      )
      .join();

  final transactionRows = data.recentTransactions.isEmpty
      ? '<div>Transactions will appear here once sales are made.</div>'
      : data.recentTransactions
            .map(
              (tx) =>
                  '''
            <div class="transaction-row">
              <span>${_escape(tx.orderNumber.isNotEmpty ? tx.orderNumber : 'Order #${tx.orderId}')} · ${_escape(_title(tx.paymentType))}</span>
              <strong>${_peso(tx.amount)} · ${_escape(_timeLabel(tx.paidAt))}</strong>
            </div>
          ''',
            )
            .join();

  return '''
    <div class="report">
      <div class="title">Shift Report</div>
      <div class="subtitle">View current shift performance, payments, and end-of-day summary.</div>

      <div class="summary-grid">
        <div class="summary-card"><div class="summary-label">Orders Handled</div><div class="summary-value">${data.ordersHandled}</div></div>
        <div class="summary-card"><div class="summary-label">Sales Total</div><div class="summary-value">${_peso(data.salesTotal)}</div></div>
        <div class="summary-card"><div class="summary-label">Cash Collected</div><div class="summary-value">${_peso(cash)}</div></div>
        <div class="summary-card"><div class="summary-label">Non-Cash</div><div class="summary-value">${_peso(nonCash)}</div></div>
      </div>

      <div class="section">
        <div class="section-title">Current Shift Info</div>
        <div class="info-row"><span class="info-label">Cashier Name</span><strong>${_escape(data.cashier.name)}</strong></div>
        <div class="info-row"><span class="info-label">Shift Start Time</span><strong>${_escape(_timeLabel(data.shiftStartTime))}</strong></div>
        <div class="info-row"><span class="info-label">Shift Date</span><strong>${_escape(data.shiftDate)}</strong></div>
        <div class="info-row"><span class="info-label">Status</span><strong>LOCKED</strong></div>
      </div>

      <div class="section">
        <div class="section-title">Payment Breakdown</div>
        $paymentRows
        <div class="payment-total">Total: ${_peso(data.salesTotal)}</div>
      </div>

      <div class="section">
        <div class="section-title">Recent Transactions</div>
        $transactionRows
      </div>
    </div>
  ''';
}

double _paymentTotal(CashierShiftData data, String method) {
  for (final entry in data.paymentBreakdown) {
    if (entry.method == method) return entry.totalAmount;
  }
  return 0;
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

String _timeLabel(DateTime? value) {
  if (value == null) return '-';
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
