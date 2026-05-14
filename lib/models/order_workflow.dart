class OrderWorkflowStatus {
  const OrderWorkflowStatus._();

  static const pending = 'pending';
  static const waitingPayment = 'waiting_payment';
  static const paid = 'paid';
  static const inPreparation = 'in_preparation';
  static const ready = 'ready';
  static const readyForPickup = 'ready_for_pickup';
  static const completed = 'completed';
  static const cancelled = 'cancelled';

  static const all = <String>[
    pending,
    waitingPayment,
    paid,
    inPreparation,
    ready,
    readyForPickup,
    completed,
    cancelled,
  ];
}

class OrderWorkflowRole {
  const OrderWorkflowRole._();

  static const customer = 'customer';
  static const cashier = 'cashier';
  static const barista = 'barista';
  static const deliveryRider = 'delivery_rider';
  static const admin = 'admin';

  static const all = <String>[
    customer,
    cashier,
    barista,
    deliveryRider,
    admin,
  ];
}
