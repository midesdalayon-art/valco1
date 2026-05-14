import '../models/admin_order.dart';
import '../models/admin_report.dart';

Future<void> printAdminReport({
  required AdminReportData reports,
  required List<AdminOrder> orders,
  required DateTime selectedDate,
  required DateTime generatedAt,
}) async {
  throw UnsupportedError('Report printing is only available on Flutter web.');
}
