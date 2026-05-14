import '../models/cashier_shift_data.dart';
import 'shift_report_printer_stub.dart'
    if (dart.library.html) 'shift_report_printer_web.dart'
    as printer;

Future<void> printShiftReport(CashierShiftData data) {
  return printer.printShiftReport(data);
}
