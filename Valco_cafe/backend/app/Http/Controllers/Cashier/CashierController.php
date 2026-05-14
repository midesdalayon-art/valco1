<?php

namespace App\Http\Controllers\Cashier;

use App\Http\Controllers\Concerns\ExecutesDatabaseTransactions;
use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Http\Requests\Cashier\StoreCashierOrderRequest;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Payment;
use App\Models\StaffLog;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Carbon;
use Symfony\Component\HttpFoundation\Response;

class CashierController extends Controller
{
    use ExecutesDatabaseTransactions;

    public function dashboard(Request $request)
    {
        $today = now()->toDateString();
        $ordersToday = Order::query()->whereDate('ordered_at', $today);
        $salesToday = Payment::query()
            ->where('status', Payment::STATUS_PAID)
            ->whereDate('paid_at', $today)
            ->sum('amount');

        return response()->json([
            'awaiting_payment_count' => (clone $ordersToday)
                ->where('status', Order::STATUS_PENDING)
                ->count(),
            'paid_preparing_count' => (clone $ordersToday)
                ->whereIn('status', [Order::STATUS_PAID, Order::STATUS_PREPARING])
                ->count(),
            'ready_count' => (clone $ordersToday)
                ->whereIn('status', [
                    Order::STATUS_READY_FOR_HANDOFF,
                    Order::STATUS_READY,
                ])
                ->count(),
            'ready_for_rider_count' => (clone $ordersToday)
                ->where('status', Order::STATUS_READY_FOR_RIDER)
                ->count(),
            'completed_today_count' => (clone $ordersToday)
                ->where('status', Order::STATUS_COMPLETED)
                ->count(),
            'sales_today_total' => (float) $salesToday,
        ]);
    }

    public function orders(Request $request)
    {
        $validated = $request->validate([
            'status_group' => ['nullable', 'in:awaiting_payment,paid_preparing,ready,ready_for_rider,completed'],
            'search' => ['nullable', 'string', 'max:120'],
            'payment_status' => ['nullable', 'in:' . implode(',', Order::PAYMENT_STATUSES)],
        ]);

        $orders = $this->cashierOrdersQuery()
            ->when(
                ! empty($validated['status_group']),
                fn ($query) => $this->applyStatusGroupFilter($query, $validated['status_group'])
            )
            ->when(
                ! empty($validated['payment_status']),
                fn ($query) => $query->where('payment_status', $validated['payment_status'])
            )
            ->when(
                ! empty($validated['search']),
                fn ($query) => $this->applySearch($query, $validated['search'])
            )
            ->orderByRaw("CASE status
                WHEN 'pending_payment' THEN 1
                WHEN 'paid' THEN 2
                WHEN 'preparing' THEN 3
                WHEN 'ready_for_handoff' THEN 4
                WHEN 'ready_for_rider' THEN 5
                WHEN 'ready' THEN 6
                WHEN 'out_for_delivery' THEN 7
                WHEN 'completed' THEN 8
                ELSE 9 END")
            ->orderBy('ordered_at')
            ->get();

        return response()->json([
            'orders' => $orders
                ->map(fn ($order) => (new OrderResource($order))->resolve())
                ->values(),
        ]);
    }

    public function show(Order $order)
    {
        return new OrderResource($order->load($this->orderRelations()));
    }

    public function lock(Order $order, Request $request)
    {
        $user = $request->user();

        $lockedOrder = $this->runDatabaseTransaction(function () use ($order, $user) {
            $lockedOrder = Order::query()
                ->with($this->orderRelations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $this->releaseExpiredCashierLock($lockedOrder);

            if (! in_array($lockedOrder->status, Order::CASHIER_LOCKABLE_STATUSES, true)) {
                abort(response()->json([
                    'message' => 'Order already processed',
                ], Response::HTTP_CONFLICT));
            }

            if ($this->isLockedByAnotherCashier($lockedOrder, $user?->id)) {
                abort($this->lockConflictResponse($lockedOrder));
            }

            if (! $lockedOrder->isLockedByUser($user?->id)) {
                $lockedOrder->update([
                    'locked_by' => $user?->id,
                    'locked_at' => now(),
                ]);
            }

            return $lockedOrder->fresh($this->orderRelations());
        }, 'The order lock could not be applied. No changes were saved.');

        return new OrderResource($lockedOrder);
    }

    public function unlock(Order $order, Request $request)
    {
        $user = $request->user();

        $unlockedOrder = $this->runDatabaseTransaction(function () use ($order, $user) {
            $lockedOrder = Order::query()
                ->with($this->orderRelations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $this->releaseExpiredCashierLock($lockedOrder);

            if ($lockedOrder->locked_by === $user?->id || ! $lockedOrder->hasActiveCashierLock()) {
                $lockedOrder->update([
                    'locked_by' => null,
                    'locked_at' => null,
                ]);
            }

            return $lockedOrder->fresh($this->orderRelations());
        }, 'The order lock could not be released. No changes were saved.');

        return new OrderResource($unlockedOrder);
    }

    public function payments(Request $request)
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:120'],
        ]);

        $orders = $this->cashierOrdersQuery()
            ->where(function ($query) {
                $query
                    ->where('payment_status', '!=', Order::PAYMENT_STATUS_PAID)
                    ->orWhere(function ($paymentQuery) {
                        $paymentQuery
                            ->whereHas('payments', function ($payments) {
                                $payments
                                    ->where('method', Payment::METHOD_E_WALLET)
                                    ->where('status', '!=', Payment::STATUS_PAID);
                            });
                    });
            })
            ->when(
                ! empty($validated['search']),
                fn ($query) => $this->applySearch($query, $validated['search'])
            )
            ->orderBy('ordered_at')
            ->get();

        return response()->json([
            'orders' => $orders
                ->map(fn ($order) => (new OrderResource($order))->resolve())
                ->values(),
        ]);
    }

    public function store(StoreCashierOrderRequest $request)
    {
        $validated = $request->validated();
        $user = $request->user();

        $order = $this->runDatabaseTransaction(function () use ($validated, $user) {
            $subtotal = 0;
            $itemsPayload = [];

            foreach ($validated['items'] as $item) {
                $menuItem = MenuItem::query()->notArchived()->findOrFail($item['menu_item_id']);
                $lineTotal = $menuItem->price * $item['quantity'];
                $subtotal += $lineTotal;

                $itemsPayload[] = [
                    'menu_item_id' => $menuItem->id,
                    'item_name' => $menuItem->name,
                    'quantity' => $item['quantity'],
                    'unit_price' => $menuItem->price,
                    'line_total' => $lineTotal,
                    'notes' => $item['notes'] ?? null,
                ];
            }

            $total = $subtotal;
            $paymentData = $validated['payment'] ?? null;

            if ($paymentData !== null) {
                $paymentAmount = (float) $paymentData['amount'];
                if (abs($paymentAmount - $total) > 0.01) {
                    abort(response()->json([
                        'message' => 'Payment amount does not match the calculated order total.',
                    ], Response::HTTP_UNPROCESSABLE_ENTITY));
                }
            }

            $paymentStatus = $paymentData['status'] ?? Payment::STATUS_PENDING;
            $isPaid = $paymentStatus === Payment::STATUS_PAID;
            $cashReceived = $paymentData['cash_received'] ?? null;

            if (($paymentData['method'] ?? null) === Payment::METHOD_CASH &&
                $cashReceived !== null &&
                (float) $cashReceived < $total) {
                abort(response()->json([
                    'message' => 'Cash received must be at least the order total.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $order = Order::query()->create([
                'order_number' => $this->generateOrderNumber(),
                'queue_number' => $this->nextQueueNumber(),
                'user_id' => null,
                'handled_by_user_id' => $user?->id,
                'cashier_id' => $user?->id,
                'source' => Order::SOURCE_CASHIER,
                'order_type' => $validated['order_type'] ?? Order::ORDER_TYPE_DINE_IN,
                'customer_name' => $validated['customer_name']
                    ?? $validated['guest_name']
                    ?? 'Walk-in Customer',
                'customer_phone' => $validated['customer_phone']
                    ?? $validated['guest_phone']
                    ?? null,
                'customer_notes' => $validated['customer_notes']
                    ?? $validated['notes']
                    ?? null,
                'guest_name' => $validated['customer_name']
                    ?? $validated['guest_name']
                    ?? 'Walk-in Customer',
                'guest_phone' => $validated['customer_phone']
                    ?? $validated['guest_phone']
                    ?? null,
                'pickup_name' => $validated['pickup_name']
                    ?? $validated['customer_name']
                    ?? $validated['guest_name']
                    ?? 'Walk-in Customer',
                'delivery_address' => null,
                'notes' => $validated['customer_notes']
                    ?? $validated['notes']
                    ?? null,
                'status' => $isPaid ? Order::STATUS_PAID : Order::STATUS_PENDING,
                'payment_status' => $paymentStatus,
                'subtotal' => $subtotal,
                'delivery_fee' => 0,
                'total' => $total,
                'ordered_at' => now(),
            ]);

            $order->items()->createMany($itemsPayload);

            if ($paymentData !== null) {
                $reference = $paymentData['reference'] ?? null;

                if (($paymentData['method'] ?? null) === Payment::METHOD_E_WALLET &&
                    ! empty($paymentData['wallet_provider'])) {
                    $reference = trim(implode(' | ', array_filter([
                        strtoupper((string) $paymentData['wallet_provider']),
                        $reference,
                    ])));
                }

                $order->payments()->create([
                    'method' => $paymentData['method'],
                    'amount' => $paymentData['amount'],
                    'status' => $paymentStatus,
                    'reference_number' => $reference,
                    'cash_received' => $cashReceived,
                    'change_amount' => $isPaid && $cashReceived !== null
                        ? round((float) $cashReceived - $total, 2)
                        : null,
                    'paid_at' => $isPaid ? now() : null,
                ]);
            }

            $order->statusLogs()->create([
                'from_status' => null,
                'to_status' => $order->status,
                'changed_by' => $user?->id,
                'role' => 'cashier',
                'remarks' => $isPaid
                    ? 'Cashier created and paid POS order.'
                    : 'Cashier created POS order awaiting payment.',
            ]);

            StaffLog::query()->create([
                'user_id' => $user->id,
                'order_id' => $order->id,
                'action' => 'cashier_pos_order_created',
                'meta' => [
                    'source' => Order::SOURCE_CASHIER,
                    'order_type' => $order->order_type,
                    'payment_status' => $order->payment_status,
                ],
            ]);

            return $order->fresh($this->orderRelations());
        }, 'The POS order could not be created. No changes were saved.');

        return (new OrderResource($order))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function receipts(Request $request)
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:120'],
        ]);

        $orders = $this->cashierOrdersQuery()
            ->where('payment_status', Order::PAYMENT_STATUS_PAID)
            ->when(
                ! empty($validated['search']),
                fn ($query) => $this->applySearch($query, $validated['search'])
            )
            ->orderByDesc('ordered_at')
            ->get();

        return response()->json([
            'orders' => $orders
                ->map(fn ($order) => (new OrderResource($order))->resolve())
                ->values(),
        ]);
    }

    public function shift(Request $request)
    {
        $user = $request->user();
        $today = now()->toDateString();

        $handledOrdersQuery = Order::query()
            ->where('handled_by_user_id', $user?->id)
            ->whereDate('ordered_at', $today);

        $paymentBreakdown = Payment::query()
            ->selectRaw('method, COALESCE(SUM(amount), 0) as total_amount, COUNT(*) as total_count')
            ->join('orders', 'orders.id', '=', 'payments.order_id')
            ->where('orders.handled_by_user_id', $user?->id)
            ->where('payments.status', Payment::STATUS_PAID)
            ->whereDate('payments.paid_at', $today)
            ->groupBy('method')
            ->orderBy('method')
            ->get()
            ->map(fn ($row) => [
                'method' => $row->method,
                'total_amount' => (float) $row->total_amount,
                'total_count' => (int) $row->total_count,
            ])
            ->values();

        $salesPaymentsQuery = Payment::query()
            ->join('orders', 'orders.id', '=', 'payments.order_id')
            ->where('orders.handled_by_user_id', $user?->id)
            ->where('payments.status', Payment::STATUS_PAID)
            ->whereDate('payments.paid_at', $today);

        $recentTransactions = (clone $salesPaymentsQuery)
            ->select([
                'orders.id as order_id',
                'orders.order_number',
                'payments.amount',
                'payments.method',
                'payments.paid_at',
            ])
            ->orderByDesc('payments.paid_at')
            ->limit(5)
            ->get()
            ->map(fn ($payment) => [
                'order_id' => (int) $payment->order_id,
                'order_number' => (string) $payment->order_number,
                'amount' => (float) $payment->amount,
                'payment_type' => (string) $payment->method,
                'paid_at' => optional($payment->paid_at)?->toISOString(),
            ])
            ->values();

        $shiftStartedAt = collect([
            (clone $handledOrdersQuery)->min('ordered_at'),
            (clone $salesPaymentsQuery)->min('payments.paid_at'),
            StaffLog::query()
                ->where('user_id', $user?->id)
                ->whereDate('created_at', $today)
                ->min('created_at'),
        ])->filter()->sort()->first();

        return response()->json([
            'cashier' => [
                'id' => $user?->id,
                'name' => $user?->name,
                'email' => $user?->email,
                'phone' => $user?->phone,
            ],
            'shift_date' => $today,
            'shift_start_time' => Carbon::parse($shiftStartedAt ?? now())->toISOString(),
            'orders_handled' => (clone $handledOrdersQuery)->count(),
            'sales_total' => (float) (clone $salesPaymentsQuery)->sum('payments.amount'),
            'payment_breakdown' => $paymentBreakdown,
            'recent_transactions' => $recentTransactions,
            'actions_logged' => StaffLog::query()
                ->where('user_id', $user?->id)
                ->whereDate('created_at', $today)
                ->count(),
        ]);
    }

    private function cashierOrdersQuery()
    {
        return Order::query()
            ->with($this->orderRelations())
            ->whereIn('status', Order::CASHIER_WORKSPACE_STATUSES);
    }

    private function orderRelations(): array
    {
        return [
            'user.role',
            'rider.role',
            'handledBy.role',
            'cashier.role',
            'barista.role',
            'deliveryRider.role',
            'lockedBy.role',
            'items.menuItem',
            'payments',
            'statusLogs.changedBy.role',
        ];
    }

    private function releaseExpiredCashierLock(Order $order): void
    {
        if ($order->locked_by === null || $order->locked_at === null) {
            return;
        }

        if ($order->hasActiveCashierLock()) {
            return;
        }

        $order->update([
            'locked_by' => null,
            'locked_at' => null,
        ]);
    }

    private function isLockedByAnotherCashier(Order $order, ?int $userId): bool
    {
        return $order->hasActiveCashierLock()
            && $order->locked_by !== null
            && (int) $order->locked_by !== (int) $userId;
    }

    private function lockConflictResponse(Order $order)
    {
        $lockOwner = $order->lockedBy?->name ?: 'another cashier';

        return response()->json([
            'message' => "Order is locked by {$lockOwner}",
            'order' => (new OrderResource($order->fresh($this->orderRelations())))->resolve(),
        ], Response::HTTP_CONFLICT);
    }

    private function applyStatusGroupFilter($query, string $statusGroup)
    {
        return match ($statusGroup) {
            'awaiting_payment' => $query->where('status', Order::STATUS_PENDING),
            'paid_preparing' => $query->whereIn('status', [
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
            ]),
            'ready' => $query->whereIn('status', [
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY,
            ]),
            'ready_for_rider' => $query->where('status', Order::STATUS_READY_FOR_RIDER),
            'completed' => $query->whereIn('status', [
                Order::STATUS_OUT_FOR_DELIVERY,
                Order::STATUS_COMPLETED,
            ]),
            default => $query,
        };
    }

    private function applySearch($query, string $search)
    {
        return $query->where(function ($builder) use ($search) {
            $builder
                ->where('order_number', 'like', "%{$search}%")
                ->orWhere('guest_name', 'like', "%{$search}%")
                ->orWhere('guest_phone', 'like', "%{$search}%")
                ->orWhere('pickup_name', 'like', "%{$search}%")
                ->orWhereHas('user', function ($userQuery) use ($search) {
                    $userQuery
                        ->where('name', 'like', "%{$search}%")
                        ->orWhere('phone', 'like', "%{$search}%");
                });
        });
    }

    private function generateOrderNumber(): string
    {
        return 'VC' . now()->format('YmdHis') . random_int(10, 99);
    }

    private function nextQueueNumber(): int
    {
        return (int) Order::query()
            ->whereDate('ordered_at', now()->toDateString())
            ->max('queue_number') + 1;
    }
}
