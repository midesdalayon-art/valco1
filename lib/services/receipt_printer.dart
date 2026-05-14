import '../models/admin_order.dart';
import 'receipt_printer_stub.dart'
    if (dart.library.html) 'receipt_printer_web.dart'
    as printer;

Future<void> printReceipt(AdminOrder order) {
  return printer.printReceipt(order);
}
