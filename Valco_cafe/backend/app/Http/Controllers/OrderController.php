<?php

namespace App\Http\Controllers;

use App\Exceptions\DeliveryFeeException;
use App\Http\Controllers\Concerns\ExecutesDatabaseTransactions;
use App\Http\Resources\OrderResource;
use App\Http\Requests\Order\StoreOrderRequest;
use App\Http\Requests\Order\StoreDeliveryTrackingRequest;
use App\Http\Requests\Order\UpdateDeliveryStatusRequest;
use App\Http\Requests\Order\UpdateOrderStatusRequest;
use App\Http\Requests\Order\VerifyOrderPaymentRequest;
use App\Models\MenuItem;
use App\Models\CustomerNotification;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\Payment;
use App\Models\StaffLog;
use App\Services\DeliveryFeeService;
use App\Support\OrderWorkflow;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Symfony\Component\HttpFoundation\Response;

class OrderController extends Controller
{
    use ExecutesDatabaseTransactions;

    private const TRANSITIONS = [
        Order::STATUS_PENDING => [Order::STATUS_PAID, Order::STATUS_CANCELLED],
        Order::STATUS_PAID => [Order::STATUS_PREPARING, Order::STATUS_CANCELLED],
        Order::STATUS_PREPARING => [
            Order::STATUS_READY_FOR_HANDOFF,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_READY,
            Order::STATUS_CANCELLED,
        ],
        Order::STATUS_READY_FOR_RIDER => [Order::STATUS_OUT_FOR_DELIVERY, Order::STATUS_CANCELLED],
        Order::STATUS_RIDER_READY => [Order::STATUS_OUT_FOR_DELIVERY, Order::STATUS_CANCELLED],
        Order::STATUS_READY_FOR_HANDOFF => [Order::STATUS_READY_FOR_RIDER, Order::STATUS_COMPLETED, Order::STATUS_CANCELLED],
        Order::STATUS_READY => [
            Order::STATUS_READY_FOR_HANDOFF,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_OUT_FOR_DELIVERY,
            Order::STATUS_COMPLETED,
            Order::STATUS_CANCELLED,
        ],
        Order::STATUS_OUT_FOR_DELIVERY => [Order::STATUS_COMPLETED, Order::STATUS_CANCELLED],
        Order::STATUS_DELIVERED => [],
        Order::STATUS_COMPLETED => [],
        Order::STATUS_CANCELLED => [],
    ];

    public function store(StoreOrderRequest $request, DeliveryFeeService $deliveryFeeService)
    {
        $validated = $request->validated();
        $tipAmount = (float) ($validated['tip_amount'] ?? 0);
        $source = $this->resolvePublicSource($validated['order_channel'] ?? null);
        $orderType = $validated['order_type'] ?? $this->defaultOrderTypeForSource($source);
        $deliveryAddress = $validated['delivery_address']
            ?? trim(implode(', ', array_filter([
                $request->user()?->address_line,
                $request->user()?->address_city,
            ]))) ?: null;

        if ($orderType === Order::ORDER_TYPE_DELIVERY && empty($deliveryAddress)) {
            return response()->json([
                'message' => 'Delivery address is required for delivery orders.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $deliveryFee = 0.0;
        if ($orderType === Order::ORDER_TYPE_DELIVERY) {
            try {
                $deliveryFee = (float) $deliveryFeeService
                    ->quoteForAddress((string) $deliveryAddress)['delivery_fee'];
            } catch (DeliveryFeeException $exception) {
                return response()->json([
                    'message' => $exception->getMessage(),
                ], Response::HTTP_UNPROCESSABLE_ENTITY);
            }
        }

        $order = $this->runDatabaseTransaction(function () use ($validated, $request, $source, $orderType, $deliveryAddress, $deliveryFee, $tipAmount) {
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

            $total = $subtotal + $tipAmount + $deliveryFee;

            if (isset($validated['payment'])) {
                $paymentAmount = (float) $validated['payment']['amount'];
                if (abs($paymentAmount - $total) > 0.01) {
                    abort(response()->json([
                        'message' => 'Payment amount does not match the calculated order total.',
                    ], Response::HTTP_UNPROCESSABLE_ENTITY));
                }
            }

            $order = Order::create([
                'order_number' => $this->generateOrderNumber(),
                'user_id' => $request->user()?->id,
                'source' => $source,
                'order_type' => $orderType,
                'guest_name' => $validated['guest_name'] ?? null,
                'guest_phone' => $validated['guest_phone'] ?? null,
                'pickup_name' => $validated['pickup_name'] ?? $validated['guest_name'] ?? null,
                'delivery_address' => $deliveryAddress,
                'notes' => $validated['notes'] ?? null,
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_STATUS_PENDING,
                'subtotal' => $subtotal,
                'delivery_fee' => $deliveryFee,
                'total' => $total,
                'ordered_at' => now(),
            ]);

            $order->items()->createMany($itemsPayload);

            $order->statusLogs()->create([
                'from_status' => null,
                'to_status' => $order->status,
                'changed_by' => $request->user()?->id,
                'role' => $this->workflowRoleForUser($request->user()),
                'remarks' => 'Customer order created.',
            ]);

            if (isset($validated['payment'])) {
                $paymentData = $validated['payment'];
                $paymentStatus = $paymentData['status'] ?? Payment::STATUS_PAID;
                $isPaid = $paymentStatus === Payment::STATUS_PAID;
                $previousStatus = $order->status;

                $order->payments()->create([
                    'method' => $paymentData['method'],
                    'amount' => $paymentData['amount'],
                    'status' => $paymentStatus,
                    'reference_number' => $paymentData['reference'] ?? null,
                    'paid_at' => $isPaid ? now() : null,
                ]);

                $order->update([
                    'status' => $isPaid ? Order::STATUS_PAID : Order::STATUS_PENDING,
                    'payment_status' => $paymentStatus,
                ]);

                if ($previousStatus !== $order->status) {
                    $order->statusLogs()->create([
                        'from_status' => $previousStatus,
                        'to_status' => $order->status,
                        'changed_by' => $request->user()?->id,
                        'role' => $this->workflowRoleForUser($request->user()),
                        'remarks' => 'Payment submitted with customer order.',
                    ]);
                }
            }

            return $order->fresh($this->orderRelations());
        }, 'The order could not be created. No changes were saved.');

        return (new OrderResource($order))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function history(Request $request)
    {
        $user = $request->user();

        if (! $user) {
            return response()->json(['message' => 'Unauthorized.'], Response::HTTP_UNAUTHORIZED);
        }

        $orders = Order::query()
            ->with($this->historyRelations())
            ->where('user_id', $user->id)
            ->orderByDesc('created_at')
            ->limit(25)
            ->get();

        return response()->json(
            $orders->map(fn ($order) => (new OrderResource($order))->resolve())
        );
    }

    public function show(Request $request, Order $order)
    {
        $user = $request->user();
        $relations = $this->showRelations();

        if ($user && $user->hasRole('admin', 'cashier', 'barista', 'delivery_rider')) {
            return new OrderResource($order->load([...$relations, 'user.role', 'rider.role', 'handledBy']));
        }

        if ($user && $order->user_id === $user->id) {
            return new OrderResource($order->load([...$relations, 'rider.role', 'handledBy']));
        }

        return response()->json(['message' => 'Order not found.'], Response::HTTP_NOT_FOUND);
    }

    public function updateStatus(UpdateOrderStatusRequest $request, Order $order)
    {
        $newStatus = $request->validated('status');
        $user = $request->user();

        $updatedOrder = $this->runDatabaseTransaction(function () use ($order, $newStatus, $user) {
            $lockedOrder = Order::query()
                ->with($this->orderRelations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $this->releaseExpiredCashierLock($lockedOrder);

            $currentStatus = $lockedOrder->status;

            if ($currentStatus === $newStatus || in_array($currentStatus, [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED], true)) {
                abort(response()->json([
                    'message' => 'Order already processed',
                ], Response::HTTP_CONFLICT));
            }

            $this->assertRoleCanMoveOrder($user, $newStatus);

            if ($this->isCashierUser($user) && $this->isLockedByAnotherCashier($lockedOrder, $user?->id)) {
                abort($this->cashierLockConflictResponse($lockedOrder));
            }

            if ($currentStatus === Order::STATUS_PREPARING && $newStatus !== Order::STATUS_CANCELLED) {
                $expectedReadyStatus = $lockedOrder->isDeliveryOrder()
                    ? Order::STATUS_READY_FOR_RIDER
                    : Order::STATUS_READY_FOR_HANDOFF;

                if (! in_array($newStatus, [$expectedReadyStatus, Order::STATUS_READY], true)) {
                    abort(response()->json([
                        'message' => $lockedOrder->isDeliveryOrder()
                            ? 'Delivery orders must move from preparing to ready for rider.'
                            : 'Dine-in and pickup orders must move from preparing to ready for handoff.',
                    ], Response::HTTP_UNPROCESSABLE_ENTITY));
                }
            }

            if (! in_array($newStatus, self::TRANSITIONS[$currentStatus] ?? [], true)) {
                abort(response()->json([
                    'message' => sprintf('Invalid transition: %s -> %s', $currentStatus, $newStatus),
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if ($newStatus === Order::STATUS_OUT_FOR_DELIVERY && $lockedOrder->order_type !== Order::ORDER_TYPE_DELIVERY) {
                abort(response()->json([
                    'message' => 'Only delivery orders can be marked out for delivery.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if (
                in_array($newStatus, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY], true) &&
                $lockedOrder->order_type !== Order::ORDER_TYPE_DELIVERY
            ) {
                abort(response()->json([
                    'message' => 'Only delivery orders can be confirmed for rider pickup.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if (
                in_array($newStatus, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY], true) &&
                $lockedOrder->payment_status !== Order::PAYMENT_STATUS_PAID
            ) {
                abort(response()->json([
                    'message' => 'Payment must be confirmed before handing a delivery order to the rider queue.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if (
                $newStatus === Order::STATUS_OUT_FOR_DELIVERY &&
                $lockedOrder->order_type === Order::ORDER_TYPE_DELIVERY &&
                $this->isCashierUser($user)
            ) {
                abort(response()->json([
                    'message' => 'Only the rider can move a delivery order out for delivery after pickup.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if ($newStatus === Order::STATUS_DELIVERED && $lockedOrder->order_type !== Order::ORDER_TYPE_DELIVERY) {
                abort(response()->json([
                    'message' => 'Only delivery orders can be marked delivered.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if (
                $newStatus === Order::STATUS_COMPLETED &&
                $lockedOrder->order_type === Order::ORDER_TYPE_DELIVERY &&
                $this->isCashierUser($user)
            ) {
                abort(response()->json([
                    'message' => 'Delivery orders can only be completed by the rider after handoff.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $payload = ['status' => $newStatus];

            if ($newStatus === Order::STATUS_PAID) {
                $payload['payment_status'] = Order::PAYMENT_STATUS_PAID;
                $payload['handled_by_user_id'] = $user?->id;
                $payload['cashier_id'] = $user?->id;
                $payload['locked_by'] = null;
                $payload['locked_at'] = null;

                $lockedOrder->payments()
                    ->where('status', Payment::STATUS_PENDING)
                    ->update([
                        'status' => Payment::STATUS_PAID,
                        'paid_at' => now(),
                    ]);
            }

            if ($newStatus === Order::STATUS_PREPARING) {
                $payload['barista_id'] = $user?->id;
                $payload['preparation_started_at'] = $lockedOrder->preparation_started_at ?? now();
                $payload['prepared_at'] = null;
            }

            if (in_array($newStatus, [
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_RIDER_READY,
                Order::STATUS_READY,
            ], true)) {
                $payload['preparation_started_at'] = $lockedOrder->preparation_started_at ?? now();
                $payload['prepared_at'] = $lockedOrder->prepared_at ?? now();
            }

            if ($newStatus === Order::STATUS_READY_FOR_HANDOFF && $this->isCashierUser($user)) {
                $payload['handled_by_user_id'] = $user?->id;
                $payload['cashier_id'] = $user?->id;
                $payload['locked_by'] = null;
                $payload['locked_at'] = null;
            }

            if ($newStatus === Order::STATUS_COMPLETED) {
                $payload['completed_at'] = now();
                $payload['handled_by_user_id'] = $user?->id;
                $payload['cashier_id'] = $user?->id;
                $payload['locked_by'] = null;
                $payload['locked_at'] = null;
            }

            if ($newStatus === Order::STATUS_CANCELLED) {
                $payload['cancelled_at'] = now();
                $payload['locked_by'] = null;
                $payload['locked_at'] = null;
            }

            if ($newStatus === Order::STATUS_OUT_FOR_DELIVERY) {
                $payload['delivery_status'] = Order::DELIVERY_STATUS_ON_THE_WAY;
                $payload['on_the_way_at'] = now();
            }

            if (in_array($newStatus, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY], true)) {
                $payload['delivery_status'] = Order::DELIVERY_STATUS_ASSIGNED;
                $payload['assigned_at'] = $lockedOrder->assigned_at ?? now();
                $payload['locked_by'] = null;
                $payload['locked_at'] = null;
            }

            $lockedOrder->update($payload);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => $newStatus,
                'changed_by' => $user?->id,
                'role' => $this->workflowRoleForUser($user),
                'remarks' => 'Order status updated through role workflow.',
            ]);

            if ($newStatus === Order::STATUS_READY_FOR_HANDOFF && $lockedOrder->user_id !== null) {
                CustomerNotification::query()->create([
                    'user_id' => $lockedOrder->user_id,
                    'type' => 'order_ready_for_pickup',
                    'title' => 'Order ready for pickup',
                    'message' => sprintf('Order %s is ready for pickup.', $lockedOrder->order_number),
                    'is_read' => false,
                ]);
            }

            if (in_array($newStatus, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY], true)) {
                $lockedOrder->delivery()->updateOrCreate(
                    ['order_id' => $lockedOrder->id],
                    [
                        'rider_id' => $lockedOrder->rider_id,
                        'status' => Delivery::STATUS_ASSIGNED,
                        'assigned_at' => $payload['assigned_at'],
                    ],
                );
            }

            StaffLog::create([
                'user_id' => $user?->id,
                'order_id' => $lockedOrder->id,
                'action' => 'order_status_updated',
                'meta' => [
                    'from' => $currentStatus,
                    'to' => $newStatus,
                ],
            ]);

            return $lockedOrder->fresh($this->orderRelations());
        }, 'The order status could not be updated. No changes were saved.');

        return new OrderResource($updatedOrder);
    }

    public function verifyPayment(VerifyOrderPaymentRequest $request, Order $order)
    {
        $validated = $request->validated();
        $method = $validated['method'];
        $cashReceived = isset($validated['cash_received']) ? (float) $validated['cash_received'] : null;
        $user = $request->user();

        $updatedOrder = $this->runDatabaseTransaction(function () use ($order, $validated, $method, $cashReceived, $user) {
            $lockedOrder = Order::query()
                ->with($this->orderRelations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $this->releaseExpiredCashierLock($lockedOrder);

            if ($lockedOrder->status !== Order::STATUS_PENDING) {
                abort(response()->json([
                    'message' => 'Order already processed',
                ], Response::HTTP_CONFLICT));
            }

            if ($this->isCashierUser($user) && $this->isLockedByAnotherCashier($lockedOrder, $user?->id)) {
                abort($this->cashierLockConflictResponse($lockedOrder));
            }

            $orderTotal = (float) $lockedOrder->total;

            if ($method === Payment::METHOD_CASH && ($cashReceived === null || $cashReceived < $orderTotal)) {
                abort(response()->json([
                    'message' => 'Cash received must be at least the order total.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $payment = $lockedOrder->payments()->latest('id')->first();
            $changeAmount = $method === Payment::METHOD_CASH && $cashReceived !== null
                ? round($cashReceived - $orderTotal, 2)
                : null;

            if (! $payment) {
                $lockedOrder->payments()->create([
                    'method' => $method,
                    'amount' => $lockedOrder->total,
                    'status' => Payment::STATUS_PAID,
                    'reference_number' => $validated['reference'] ?? null,
                    'cash_received' => $cashReceived,
                    'change_amount' => $changeAmount,
                    'paid_at' => now(),
                ]);
            } else {
                $reference = $validated['reference'] ?? $payment->reference_number;

                if ($method === Payment::METHOD_E_WALLET && ! empty($validated['wallet_provider'])) {
                    $reference = trim(implode(' | ', array_filter([
                        strtoupper((string) $validated['wallet_provider']),
                        $reference,
                    ])));
                }

                $payment->update([
                    'method' => $method,
                    'amount' => $payment->amount ?: $lockedOrder->total,
                    'status' => Payment::STATUS_PAID,
                    'reference_number' => $reference,
                    'cash_received' => $cashReceived,
                    'change_amount' => $changeAmount,
                    'paid_at' => now(),
                ]);
            }

            $lockedOrder->update([
                'status' => Order::STATUS_PAID,
                'payment_status' => Order::PAYMENT_STATUS_PAID,
                'handled_by_user_id' => $user?->id,
                'cashier_id' => $user?->id,
                'locked_by' => null,
                'locked_at' => null,
            ]);

            $lockedOrder->statusLogs()->create([
                'from_status' => Order::STATUS_PENDING,
                'to_status' => Order::STATUS_PAID,
                'changed_by' => $user?->id,
                'role' => OrderWorkflow::ROLE_CASHIER,
                'remarks' => 'Cashier verified payment.',
            ]);

            StaffLog::create([
                'user_id' => $user?->id,
                'order_id' => $lockedOrder->id,
                'action' => 'order_payment_verified',
                'meta' => [
                    'method' => $method,
                    'wallet_provider' => $validated['wallet_provider'] ?? null,
                    'cash_received' => $cashReceived,
                    'change_due' => $changeAmount,
                ],
            ]);

            return $lockedOrder->fresh($this->orderRelations());
        }, 'The payment confirmation could not be completed. No changes were saved.');

        return new OrderResource($updatedOrder);
    }

    public function updateDelivery(UpdateDeliveryStatusRequest $request, Order $order)
    {
        $user = $request->user();
        $action = $request->validated('action');

        if (! $user || ! $user->hasRole('delivery_rider', 'admin')) {
            return response()->json(['message' => 'Only riders can update delivery actions.'], Response::HTTP_FORBIDDEN);
        }

        if (! in_array($order->status, [
            Order::STATUS_RIDER_READY,
            Order::STATUS_OUT_FOR_DELIVERY,
            Order::STATUS_COMPLETED,
            Order::STATUS_DELIVERED,
            Order::STATUS_READY,
        ], true)) {
            return response()->json(['message' => 'This order is not ready for rider actions yet.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if ($action === 'accept') {
            if (! in_array($order->status, [Order::STATUS_RIDER_READY, Order::STATUS_READY], true)) {
                return response()->json(['message' => 'Only ready-for-rider orders can be accepted.'], Response::HTTP_UNPROCESSABLE_ENTITY);
            }

            if ($order->rider_id && $order->rider_id !== $user->id) {
                return response()->json(['message' => 'This order has already been accepted by another rider.'], Response::HTTP_CONFLICT);
            }

            $order->update([
                'rider_id' => $user->id,
                'delivery_rider_id' => $user->id,
                'delivery_status' => Order::DELIVERY_STATUS_ACCEPTED,
                'rider_accepted_at' => now(),
            ]);
        }

        if ($action === 'decline') {
            if ($order->rider_id && $order->rider_id !== $user->id) {
                return response()->json(['message' => 'Only the assigned rider can decline this order.'], Response::HTTP_FORBIDDEN);
            }

            $order->update([
                'rider_id' => null,
                'delivery_rider_id' => null,
                'delivery_status' => null,
                'rider_accepted_at' => null,
                'picked_up_at' => null,
            ]);
        }

        if ($action === 'picked_up') {
            if ($order->rider_id !== $user->id) {
                return response()->json(['message' => 'Accept the order before marking it picked up.'], Response::HTTP_FORBIDDEN);
            }

            $order->update([
                'delivery_status' => Order::DELIVERY_STATUS_PICKED_UP,
                'delivery_rider_id' => $user->id,
                'picked_up_at' => now(),
                'status' => Order::STATUS_OUT_FOR_DELIVERY,
            ]);
        }

        if ($action === 'delivered') {
            if ($order->rider_id !== $user->id) {
                return response()->json(['message' => 'Accept the order before delivering it.'], Response::HTTP_FORBIDDEN);
            }

            $order->update([
                'delivery_status' => Order::DELIVERY_STATUS_DELIVERED,
                'delivery_rider_id' => $user->id,
                'delivered_at' => now(),
                'completed_at' => now(),
                'status' => Order::STATUS_COMPLETED,
                'proof_of_delivery_note' => $request->validated('proof_of_delivery_note'),
                'proof_of_delivery_photo_url' => $request->validated('proof_of_delivery_photo_url'),
                'proof_of_delivery_recipient' => $request->validated('proof_of_delivery_recipient'),
            ]);
        }

        StaffLog::create([
            'user_id' => $user->id,
            'order_id' => $order->id,
            'action' => 'order_delivery_updated',
            'meta' => [
                'delivery_action' => $action,
                'delivery_status' => $order->fresh()->delivery_status,
            ],
        ]);

        return response()->json($order->fresh($this->deliveryResponseRelations()));
    }

    public function storeTracking(StoreDeliveryTrackingRequest $request, Order $order)
    {
        $user = $request->user();

        if (! $user || ! $user->hasRole('delivery_rider', 'admin')) {
            return response()->json(['message' => 'Only riders can send live tracking updates.'], Response::HTTP_FORBIDDEN);
        }

        if ($order->rider_id !== $user->id && ! $user->hasRole('admin')) {
            return response()->json(['message' => 'Only the assigned rider can track this order.'], Response::HTTP_FORBIDDEN);
        }

        $tracking = $order->deliveryTrackings()->create([
            'rider_id' => $user->id,
            'status_label' => $request->validated('status_label') ?? $order->delivery_status ?? $order->status,
            'location_label' => $request->validated('location_label'),
            'latitude' => $request->validated('latitude'),
            'longitude' => $request->validated('longitude'),
            'recorded_at' => now(),
        ]);

        return response()->json($tracking, Response::HTTP_CREATED);
    }

    public function confirmDelivered(Request $request, Order $order)
    {
        $user = $request->user();

        if (! $user || $order->user_id !== $user->id) {
            return response()->json(['message' => 'Only the customer who placed this order can confirm delivery.'], Response::HTTP_FORBIDDEN);
        }

        if (
            $order->delivery_status !== Order::DELIVERY_STATUS_DELIVERED
            && ! in_array($order->status, [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED], true)
        ) {
            return response()->json(['message' => 'This order is not marked delivered yet.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if ($order->customer_confirmed_delivery_at) {
            return response()->json($order->load($this->customerDeliveryRelations()));
        }

        $order->update([
            'customer_confirmed_delivery_at' => now(),
        ]);

        return response()->json($order->fresh($this->customerDeliveryRelations()));
    }

    public function reportDeliveryIssue(Request $request, Order $order)
    {
        $user = $request->user();

        if (! $user || $order->user_id !== $user->id) {
            return response()->json(['message' => 'Only the customer who placed this order can report a delivery issue.'], Response::HTTP_FORBIDDEN);
        }

        if (
            $order->delivery_status !== Order::DELIVERY_STATUS_DELIVERED
            && ! in_array($order->status, [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED], true)
        ) {
            return response()->json(['message' => 'This order is not marked delivered yet.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if (! $order->customer_reported_delivery_issue_at) {
            $order->update([
                'customer_reported_delivery_issue_at' => now(),
                'delivery_issue_note' => 'Customer reported a delivery issue from the mobile tracking screen.',
            ]);
        }

        return response()->json($order->fresh($this->customerDeliveryRelations()));
    }

    private function generateOrderNumber(): string
    {
        return 'VC' . now()->format('YmdHis') . random_int(10, 99);
    }

    private function resolvePublicSource(?string $orderChannel): string
    {
        return match ($orderChannel) {
            'guest_kiosk' => Order::SOURCE_KIOSK,
            default => Order::SOURCE_MOBILE_APP,
        };
    }

    private function defaultOrderTypeForSource(string $source): string
    {
        return $source === Order::SOURCE_KIOSK
            ? Order::ORDER_TYPE_DINE_IN
            : Order::ORDER_TYPE_PICKUP;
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

    private function cashierLockConflictResponse(Order $order)
    {
        $lockOwner = $order->lockedBy?->name ?: 'another cashier';

        return response()->json([
            'message' => "Order is locked by {$lockOwner}",
            'order' => (new OrderResource($order->fresh($this->orderRelations())))->resolve(),
        ], Response::HTTP_CONFLICT);
    }

    private function isCashierUser($user): bool
    {
        return $user !== null && method_exists($user, 'hasRole') && $user->hasRole('cashier');
    }

    private function workflowRoleForUser($user): string
    {
        if ($user === null || ! method_exists($user, 'hasRole')) {
            return OrderWorkflow::ROLE_CUSTOMER;
        }

        return match (true) {
            $user->hasRole('admin') => OrderWorkflow::ROLE_ADMIN,
            $user->hasRole('cashier') => OrderWorkflow::ROLE_CASHIER,
            $user->hasRole('barista') => OrderWorkflow::ROLE_BARISTA,
            $user->hasRole('delivery_rider') => OrderWorkflow::ROLE_DELIVERY_RIDER,
            default => OrderWorkflow::ROLE_CUSTOMER,
        };
    }

    private function assertRoleCanMoveOrder($user, string $newStatus): void
    {
        if ($user === null || ! method_exists($user, 'hasRole')) {
            abort(response()->json(['message' => 'Unauthorized.'], Response::HTTP_UNAUTHORIZED));
        }

        if ($user->hasRole('admin')) {
            return;
        }

        $allowedStatuses = match (true) {
            $user->hasRole('cashier') => [
                Order::STATUS_PAID,
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_COMPLETED,
            ],
            $user->hasRole('barista') => [
                Order::STATUS_PREPARING,
                Order::STATUS_READY,
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
            ],
            default => [],
        };

        if (! in_array($newStatus, $allowedStatuses, true)) {
            abort(response()->json([
                'message' => 'This role is not allowed to apply the requested order status.',
            ], Response::HTTP_FORBIDDEN));
        }
    }

    private function historyRelations(): array
    {
        $relations = [
            'items.menuItem',
            'payments',
            'rider:id,name,phone,role_id',
            'rider.role',
            'cashier:id,name,phone,role_id',
            'barista:id,name,phone,role_id',
            'deliveryRider:id,name,phone,role_id',
            'statusLogs.changedBy.role',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'latestDeliveryTracking';
        }

        return $relations;
    }

    private function showRelations(): array
    {
        $relations = [
            'items.menuItem',
            'payments',
            'rider:id,name,phone,role_id',
            'cashier:id,name,phone,role_id',
            'barista:id,name,phone,role_id',
            'deliveryRider:id,name,phone,role_id',
            'statusLogs.changedBy.role',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'latestDeliveryTracking';
        }

        return $relations;
    }

    private function deliveryResponseRelations(): array
    {
        $relations = [
            'items.menuItem',
            'payments',
            'user.role',
            'rider:id,name,phone,role_id',
            'rider.role',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'latestDeliveryTracking';
        }

        return $relations;
    }

    private function customerDeliveryRelations(): array
    {
        $relations = [
            'items.menuItem',
            'payments',
            'rider:id,name,phone,role_id',
            'rider.role',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'latestDeliveryTracking';
        }

        return $relations;
    }
}
