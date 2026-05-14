import '../models/admin_order.dart';
import '../models/admin_report.dart';
import 'admin_report_printer_stub.dart'
    if (dart.library.html) 'admin_report_printer_web.dart'
    as printer;

Future<void> printAdminReport({
  required AdminReportData reports,
  required List<AdminOrder> orders,
  required DateTime selectedDate,
  required DateTime generatedAt,
}) {
  return printer.printAdminReport(
    reports: reports,
    orders: orders,
    selectedDate: selectedDate,
    generatedAt: generatedAt,
  );
}
