// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:async';
import 'dart:html' as html;

import '../models/admin_order.dart';
import '../models/admin_report.dart';

const _printHostId = 'valco-admin-report-print-host';
const _printStyleId = 'valco-admin-report-print-style';
const _printingBodyClass = 'valco-admin-report-printing';

Future<void> printAdminReport({
  required AdminReportData reports,
  required List<AdminOrder> orders,
  required DateTime selectedDate,
  required DateTime generatedAt,
}) async {
  final document = html.document;
  final body = document.body;

  if (body == null) {
    throw StateError('Unable to access the page body for report printing.');
  }

  _ensurePrintStyle(document);
  document.getElementById(_printHostId)?.remove();

  final host = html.DivElement()
    ..id = _printHostId
    ..setInnerHtml(
      _buildReportMarkup(
        reports: reports,
        orders: orders,
        selectedDate: selectedDate,
        generatedAt: generatedAt,
      ),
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
        font-family: Arial, Helvetica, sans-serif;
      }

      #$_printHostId * {
        box-sizing: border-box;
      }

      #$_printHostId .report {
        width: 190mm;
        margin: 0;
        padding: 10mm 12mm;
        background: #ffffff;
        color: #111111;
      }

      #$_printHostId .title {
        font-size: 24px;
        font-weight: 900;
        margin-bottom: 4px;
      }

      #$_printHostId .meta {
        font-size: 12px;
        color: #444444;
        margin-bottom: 14px;
        line-height: 1.5;
      }

      #$_printHostId .section {
        margin-top: 14px;
      }

      #$_printHostId .section-title {
        font-size: 15px;
        font-weight: 800;
        margin-bottom: 8px;
      }

      #$_printHostId .summary-row {
        display: grid;
        grid-template-columns: repeat(5, minmax(0, 1fr));
        gap: 10px;
        margin-bottom: 10px;
      }

      #$_printHostId .summary-item {
        border: 1px solid #222222;
        padding: 8px 10px;
      }

      #$_printHostId .summary-label {
        font-size: 11px;
        color: #555555;
        margin-bottom: 4px;
      }

      #$_printHostId .summary-value {
        font-size: 16px;
        font-weight: 800;
      }

      #$_printHostId table {
        width: 100%;
        border-collapse: collapse;
        font-size: 11px;
      }

      #$_printHostId th,
      #$_printHostId td {
        border: 1px solid #222222;
        padding: 6px 7px;
        text-align: left;
        vertical-align: top;
      }

      #$_printHostId th {
        font-size: 10px;
        letter-spacing: 0.4px;
        text-transform: uppercase;
      }

      #$_printHostId .status-table td:last-child,
      #$_printHostId .status-table th:last-child {
        width: 100px;
      }

      #$_printHostId .source-copy {
        font-size: 12px;
        line-height: 1.5;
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
          -webkit-print-color-adjust: exact;
          print-color-adjust: exact;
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

String _buildReportMarkup({
  required AdminReportData reports,
  required List<AdminOrder> orders,
  required DateTime selectedDate,
  required DateTime generatedAt,
}) {
  final averageOrderValue = reports.orderSummary.totalOrders <= 0
      ? 0.0
      : reports.dailySales.totalPaidSales / reports.orderSummary.totalOrders;
  final sourceSummary = reports.sourceSummary.isEmpty
      ? 'No order source data is available for the selected date.'
      : reports.sourceSummary
            .map((item) => '${_title(item.source)} ${item.total}')
            .join(' · ');

  final orderRows = orders.isEmpty
      ? '''
        <tr>
          <td colspan="7">There are no reportable orders for the selected date.</td>
        </tr>
      '''
      : orders.map((order) {
          final items = order.items.isEmpty
              ? 'No items'
              : order.items
                    .map(
                      (item) => '${item.quantity}x ${_escape(item.itemName)}',
                    )
                    .join(', ');
          return '''
            <tr>
              <td>${_escape(order.orderNumber)}</td>
              <td>${_escape(order.displayCustomerName)}</td>
              <td>${_escape(_title(order.fulfillmentType ?? order.orderType ?? ''))}</td>
              <td>$items</td>
              <td>${_peso(order.total)}</td>
              <td>${_escape(_title(order.status))}</td>
              <td>${_escape(_timeLabel(order.orderedAt ?? order.createdAt))}</td>
            </tr>
          ''';
        }).join();

  final statusRows =
      [
            ('Pending', reports.orderSummary.pending),
            ('Paid', reports.orderSummary.paid),
            ('Preparing', reports.orderSummary.preparing),
            ('Ready', reports.orderSummary.ready),
            ('Out for Delivery', reports.orderSummary.outForDelivery),
            ('Completed', reports.orderSummary.completed),
            ('Cancelled', reports.orderSummary.cancelled),
          ]
          .map(
            (row) =>
                '''
      <tr>
        <td>${row.$1}</td>
        <td>${row.$2}</td>
      </tr>
    ''',
          )
          .join();

  return '''
    <div class="report">
      <div class="title">Valco Cafe Reports</div>
      <div class="meta">
        <div><strong>Report title:</strong> Daily Operations Report</div>
        <div><strong>Selected date:</strong> ${_escape(_dateLabel(selectedDate))}</div>
        <div><strong>Generated time:</strong> ${_escape(_dateTimeLabel(generatedAt))}</div>
      </div>

      <div class="summary-row">
        <div class="summary-item"><div class="summary-label">Total Sales</div><div class="summary-value">${_peso(reports.dailySales.totalPaidSales)}</div></div>
        <div class="summary-item"><div class="summary-label">Total Orders</div><div class="summary-value">${reports.orderSummary.totalOrders}</div></div>
        <div class="summary-item"><div class="summary-label">Completed</div><div class="summary-value">${reports.orderSummary.completed}</div></div>
        <div class="summary-item"><div class="summary-label">Pending</div><div class="summary-value">${reports.orderSummary.pending}</div></div>
        <div class="summary-item"><div class="summary-label">Average Order Value</div><div class="summary-value">${_peso(averageOrderValue)}</div></div>
      </div>

      <div class="section">
        <div class="section-title">Orders Table</div>
        <table>
          <thead>
            <tr>
              <th>Order ID</th>
              <th>Customer</th>
              <th>Type</th>
              <th>Items</th>
              <th>Total</th>
              <th>Status</th>
              <th>Time</th>
            </tr>
          </thead>
          <tbody>
            $orderRows
          </tbody>
        </table>
      </div>

      <div class="section">
        <div class="section-title">Status Breakdown</div>
        <table class="status-table">
          <thead>
            <tr>
              <th>Status</th>
              <th>Count</th>
            </tr>
          </thead>
          <tbody>
            $statusRows
          </tbody>
        </table>
      </div>

      <div class="section">
        <div class="section-title">Source Summary</div>
        <div class="source-copy">${_escape(sourceSummary)}</div>
      </div>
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

String _peso(double value) => 'PHP ${value.toStringAsFixed(2)}';

String _title(String value) {
  if (value.isEmpty) return 'N/A';
  return value
      .replaceAll('_', ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map(
        (part) => '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
      )
      .join(' ');
}

String _dateLabel(DateTime value) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}

String _dateTimeLabel(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${_dateLabel(value)} $hour:$minute $period';
}

String _timeLabel(DateTime? value) {
  if (value == null) return 'N/A';
  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}
