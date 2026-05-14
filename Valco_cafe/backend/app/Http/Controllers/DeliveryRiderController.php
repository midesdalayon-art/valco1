<?php

namespace App\Http\Controllers;

use App\Http\Requests\Delivery\IndexDeliveryOrdersRequest;
use App\Http\Requests\Delivery\MarkDeliveredRequest;
use App\Http\Requests\Delivery\UpdateDeliveryNotesRequest;
use App\Http\Resources\DeliveryOrderResource;
use App\Models\CustomerNotification;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\Payment;
use App\Models\StaffLog;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class DeliveryRiderController extends Controller
{
    private ?array $orderColumns = null;

    public function dashboard(Request $request)
    {
        $rider = $request->user();
        $deliveries = $this->deliveriesForRider($rider->id);
        $today = now()->toDateString();

        return response()->json([
            'summary' => [
                'total_assigned_deliveries' => $deliveries->count(),
                'pending_pickups' => $deliveries->whereIn('status', [Delivery::STATUS_ASSIGNED, Delivery::STATUS_ACCEPTED])->count(),
                'active_deliveries' => $deliveries->whereIn('status', [Delivery::STATUS_PICKED_UP, Delivery::STATUS_ON_THE_WAY])->count(),
                'completed_deliveries_today' => $deliveries
                    ->filter(fn (Delivery $delivery) => optional($delivery->delivered_at)?->toDateString() === $today)
                    ->count(),
                'cancelled_deliveries' => $deliveries->where('status', Delivery::STATUS_CANCELLED)->count(),
                'today_delivery_count' => $deliveries
                    ->filter(fn (Delivery $delivery) => optional($delivery->created_at)?->toDateString() === $today)
                    ->count(),
                'today_delivery_fees' => round((float) $deliveries
                    ->filter(fn (Delivery $delivery) => optional($delivery->delivered_at)?->toDateString() === $today)
                    ->sum(fn (Delivery $delivery) => (float) ($delivery->order?->delivery_fee ?? 0)), 2),
            ],
            'alerts' => $this->buildAlerts($deliveries),
            'generated_at' => now()->toISOString(),
        ]);
    }

    public function index(IndexDeliveryOrdersRequest $request)
    {
        $validated = $request->validated();
        $deliveries = $this->deliveriesForRider(
            $request->user()->id,
            $validated['status'] ?? null,
            $validated['search'] ?? null,
            filter_var($validated['today'] ?? false, FILTER_VALIDATE_BOOLEAN),
        );

        return response()->json([
            'orders' => $deliveries->map(
                fn (Delivery $delivery) => (new DeliveryOrderResource($delivery))->resolve()
            ),
            'generated_at' => now()->toISOString(),
        ]);
    }

    public function show(Request $request, Order $order)
    {
        $delivery = $this->deliveryForOrder($order, $request->user()->id, false, true);

        if (! $delivery) {
            return response()->json(['message' => 'Delivery order not found.'], Response::HTTP_NOT_FOUND);
        }

        return new DeliveryOrderResource($delivery->load($this->relations()));
    }

    public function accept(Request $request, Order $order)
    {
        if (! $this->usesDeliveriesTable()) {
            $delivery = $this->deliveryForOrder($order, $request->user()->id, true);

            if ($delivery->status === Delivery::STATUS_CANCELLED) {
                return response()->json(['message' => 'Cancelled deliveries are locked.'], Response::HTTP_UNPROCESSABLE_ENTITY);
            }

            if ($delivery->rider_id !== null && $delivery->rider_id !== (int) $request->user()->id) {
                return response()->json(['message' => 'This delivery is not assigned to you.'], Response::HTTP_FORBIDDEN);
            }

            if (! $delivery->canTransitionTo(Delivery::STATUS_ACCEPTED)) {
                return response()->json(['message' => 'Only assigned deliveries can be accepted.'], Response::HTTP_UNPROCESSABLE_ENTITY);
            }

            $delivery = DB::transaction(function () use ($delivery, $request) {
                $delivery->update([
                    'rider_id' => $delivery->rider_id ?? $request->user()->id,
                    'status' => Delivery::STATUS_ACCEPTED,
                    'accepted_at' => now(),
                ]);

                $this->syncOrderSnapshot($delivery, [
                    'delivery_status' => Delivery::STATUS_ACCEPTED,
                    'rider_accepted_at' => $delivery->accepted_at,
                ]);

                $this->logDeliveryAction($request->user()->id, $delivery->order_id, 'delivery_accepted', [
                    'status' => Delivery::STATUS_ACCEPTED,
                ]);

                return $delivery->fresh($this->relations());
            });

            return new DeliveryOrderResource($delivery);
        }

        $delivery = DB::transaction(function () use ($order, $request) {
            $delivery = Delivery::query()
                ->where('order_id', $order->id)
                ->whereNull('rider_id')
                ->whereIn('status', [
                    Delivery::STATUS_ASSIGNED,
                    'ready_for_pickup',
                ])
                ->lockForUpdate()
                ->first();

            if (! $delivery) {
                abort(response()->json([
                    'message' => 'This delivery was already taken.',
                ], Response::HTTP_CONFLICT));
            }

            $delivery->update([
                'rider_id' => $request->user()->id,
                'status' => Delivery::STATUS_ACCEPTED,
                'accepted_at' => now(),
            ]);

            $this->syncOrderSnapshot($delivery, [
                'rider_id' => $request->user()->id,
                'delivery_status' => Delivery::STATUS_ACCEPTED,
                'rider_accepted_at' => $delivery->accepted_at,
            ]);

            $this->logDeliveryAction($request->user()->id, $delivery->order_id, 'delivery_accepted', [
                'status' => Delivery::STATUS_ACCEPTED,
            ]);

            return $delivery->fresh($this->relations());
        });

        return new DeliveryOrderResource($delivery);
    }

    public function pickedUp(Request $request, Order $order)
    {
        $delivery = $this->deliveryForOrder($order, $request->user()->id, true);
        $this->assertOwnedDelivery($delivery, $request->user()->id);

        if (! in_array($order->status, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY, Order::STATUS_READY], true)) {
            return response()->json(['message' => 'Pickup is only allowed after the cafe marks the order ready.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if (! $this->isPaymentPickupValid($order)) {
            return response()->json(['message' => 'Payment must be paid or valid for cash on delivery before pickup.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if (! $delivery->canTransitionTo(Delivery::STATUS_PICKED_UP)) {
            return response()->json(['message' => 'Only accepted deliveries can be marked as picked up.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $delivery = DB::transaction(function () use ($delivery, $request) {
            $delivery->update([
                'status' => Delivery::STATUS_PICKED_UP,
                'picked_up_at' => now(),
            ]);

            $this->syncOrderSnapshot($delivery, [
                'delivery_status' => Delivery::STATUS_PICKED_UP,
                'picked_up_at' => $delivery->picked_up_at,
                'status' => Order::STATUS_OUT_FOR_DELIVERY,
            ]);

            $this->logDeliveryAction($request->user()->id, $delivery->order_id, 'delivery_picked_up', [
                'status' => Delivery::STATUS_PICKED_UP,
            ]);

            return $delivery->fresh($this->relations());
        });

        return new DeliveryOrderResource($delivery);
    }

    public function onTheWay(Request $request, Order $order)
    {
        $delivery = $this->deliveryForOrder($order, $request->user()->id, true);
        $this->assertOwnedDelivery($delivery, $request->user()->id);

        if (! $delivery->canTransitionTo(Delivery::STATUS_ON_THE_WAY)) {
            return response()->json(['message' => 'Only picked-up deliveries can be marked as on the way.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $delivery = DB::transaction(function () use ($delivery, $request) {
            $delivery->update([
                'status' => Delivery::STATUS_ON_THE_WAY,
                'on_the_way_at' => now(),
            ]);

            $this->syncOrderSnapshot($delivery, [
                'delivery_status' => Delivery::STATUS_ON_THE_WAY,
                'on_the_way_at' => $delivery->on_the_way_at,
                'status' => Order::STATUS_OUT_FOR_DELIVERY,
            ]);

            $this->logDeliveryAction($request->user()->id, $delivery->order_id, 'delivery_on_the_way', [
                'status' => Delivery::STATUS_ON_THE_WAY,
            ]);

            return $delivery->fresh($this->relations());
        });

        return new DeliveryOrderResource($delivery);
    }

    public function delivered(MarkDeliveredRequest $request, Order $order)
    {
        $delivery = $this->deliveryForOrder($order, $request->user()->id, true);
        $this->assertOwnedDelivery($delivery, $request->user()->id);

        if (! $delivery->canTransitionTo(Delivery::STATUS_DELIVERED)) {
            return response()->json(['message' => 'Deliveries must be on the way before they can be completed.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        Log::info('delivery.delivered.request', [
            'order_id' => $order->id,
            'payload' => $request->all(),
            'has_proof_photo' => $request->hasFile('proof_photo'),
            'proof_photo' => $request->file('proof_photo')?->getClientOriginalName(),
        ]);

        $validated = $request->validated();
        $proofPath = $request->file('proof_photo')->store('delivery-proofs', 'public');
        $proofPhotoUrl = Storage::url($proofPath);
        $proofNote = $validated['proof_note'] ?? $validated['proof_of_delivery_note'] ?? null;

        $delivery = DB::transaction(function () use ($delivery, $validated, $request, $proofNote, $proofPhotoUrl) {
            $deliveryPayload = [
                'status' => Delivery::STATUS_DELIVERED,
                'delivered_at' => now(),
                'delivery_notes' => $validated['delivery_notes'] ?? $delivery->delivery_notes,
                'delivery_proof_note' => $proofNote,
                'delivery_proof_photo_url' => $proofPhotoUrl,
                'delivered_receiver_name' => $validated['receiver_name'],
            ];

            if (Schema::hasColumn('deliveries', 'proof_of_delivery_note')) {
                $deliveryPayload['proof_of_delivery_note'] = $proofNote;
            }
            if (Schema::hasColumn('deliveries', 'proof_of_delivery_photo_url')) {
                $deliveryPayload['proof_of_delivery_photo_url'] = $proofPhotoUrl;
            }
            if (Schema::hasColumn('deliveries', 'proof_of_delivery_receiver_name')) {
                $deliveryPayload['proof_of_delivery_receiver_name'] = $validated['receiver_name'];
            }

            $delivery->update($deliveryPayload);

            $orderPayload = [
                'delivery_status' => Delivery::STATUS_DELIVERED,
                'delivered_at' => $delivery->delivered_at,
                'completed_at' => $delivery->delivered_at,
                'status' => Order::STATUS_COMPLETED,
                'delivery_notes' => $delivery->delivery_notes,
                'delivery_proof_note' => $delivery->delivery_proof_note,
                'delivery_proof_photo_url' => $delivery->delivery_proof_photo_url,
                'delivered_receiver_name' => $delivery->delivered_receiver_name,
            ];

            if (Schema::hasColumn('orders', 'proof_of_delivery_note')) {
                $orderPayload['proof_of_delivery_note'] = $proofNote;
            }
            if (Schema::hasColumn('orders', 'proof_of_delivery_photo_url')) {
                $orderPayload['proof_of_delivery_photo_url'] = $proofPhotoUrl;
            }
            if (Schema::hasColumn('orders', 'proof_of_delivery_recipient')) {
                $orderPayload['proof_of_delivery_recipient'] = $validated['receiver_name'];
            }

            $this->syncOrderSnapshot($delivery, $orderPayload);

            $this->logDeliveryAction($request->user()->id, $delivery->order_id, 'delivery_completed', [
                'status' => Delivery::STATUS_DELIVERED,
                'receiver_name' => $delivery->delivered_receiver_name,
            ]);

            $this->notifyCustomer($delivery->order, 'delivery_delivered', 'Order delivered', 'Your order has been marked delivered by the rider.');

            return $delivery->fresh($this->relations());
        });

        return new DeliveryOrderResource($delivery);
    }

    public function notes(UpdateDeliveryNotesRequest $request, Order $order)
    {
        $delivery = $this->deliveryForOrder($order, $request->user()->id, true);
        $this->assertOwnedDelivery($delivery, $request->user()->id);

        if (in_array($delivery->status, [Delivery::STATUS_DELIVERED, Delivery::STATUS_CANCELLED], true)) {
            return response()->json(['message' => 'Completed or cancelled deliveries can no longer be edited.'], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $validated = $request->validated();

        $delivery->update([
            'delivery_notes' => $validated['delivery_notes'],
            'estimated_delivery_time' => $validated['estimated_delivery_time'] ?? $delivery->estimated_delivery_time,
        ]);

        $this->syncOrderSnapshot($delivery, [
            'delivery_notes' => $delivery->delivery_notes,
            'estimated_delivery_time' => $delivery->estimated_delivery_time,
        ]);

        return new DeliveryOrderResource($delivery->fresh($this->relations()));
    }

    private function baseQuery(int $riderId)
    {
        return Delivery::query()
            ->with($this->relations())
            ->where('rider_id', $riderId);
    }

    private function deliveriesForRider(
        int $riderId,
        ?string $status = null,
        ?string $search = null,
        bool $todayOnly = false,
    ) {
        if ($this->usesDeliveriesTable()) {
            $query = $this->baseQuery($riderId);

            if ($status === Delivery::STATUS_ASSIGNED) {
                $query = Delivery::query()
                    ->with($this->relations())
                    ->where(function ($builder) use ($riderId) {
                        $builder
                            ->where('rider_id', $riderId)
                            ->orWhere(function ($available) {
                                $available
                                    ->whereNull('rider_id')
                                    ->whereIn('status', [
                                        Delivery::STATUS_ASSIGNED,
                                        'ready_for_pickup',
                                    ])
                                    ->whereHas('order', function ($orderQuery) {
                                        $orderQuery
                                    ->where('order_type', Order::ORDER_TYPE_DELIVERY)
                                    ->where('payment_status', Order::PAYMENT_STATUS_PAID)
                                    ->whereIn('status', [
                                        Order::STATUS_READY_FOR_RIDER,
                                        Order::STATUS_RIDER_READY,
                                        Order::STATUS_READY,
                                    ]);
                            });
                    });
                    });
            }

            if ($status !== null && $status !== '') {
                if ($status === Delivery::STATUS_DELIVERED) {
                    $query
                        ->whereNotNull('delivered_at')
                        ->where(function ($builder) {
                            $builder
                                ->where('status', Delivery::STATUS_DELIVERED)
                                ->orWhereHas('order', function ($orderQuery) {
                                    $orderQuery
                                        ->where('order_type', Order::ORDER_TYPE_DELIVERY)
                                        ->where('status', Order::STATUS_COMPLETED);
                                });
                        });
                } elseif ($status === Delivery::STATUS_ASSIGNED) {
                    $query->where(function ($builder) {
                        $builder
                            ->where('status', Delivery::STATUS_ASSIGNED)
                            ->orWhere('status', 'ready_for_pickup');
                    });
                } else {
                    $query->where('status', $status);
                }
            }

            if ($todayOnly) {
                $query->whereDate('assigned_at', now()->toDateString());
            }

            if ($search !== null && trim($search) !== '') {
                $search = trim($search);
                $query->where(function ($builder) use ($search) {
                    $builder->whereHas('order', function ($orderQuery) use ($search) {
                        $orderQuery
                            ->where('order_number', 'ilike', "%{$search}%")
                            ->orWhere('guest_name', 'ilike', "%{$search}%")
                            ->orWhere('guest_phone', 'ilike', "%{$search}%")
                            ->orWhere('delivery_address', 'ilike', "%{$search}%")
                            ->orWhereHas('user', function ($userQuery) use ($search) {
                                $userQuery
                                    ->where('name', 'ilike', "%{$search}%")
                                    ->orWhere('phone', 'ilike', "%{$search}%");
                            });
                    });
                });
            }

            return $query
                ->orderByRaw("
                    CASE status
                        WHEN 'assigned' THEN 1
                        WHEN 'accepted' THEN 2
                        WHEN 'picked_up' THEN 3
                        WHEN 'on_the_way' THEN 4
                        WHEN 'delivered' THEN 5
                        WHEN 'cancelled' THEN 6
                        ELSE 7
                    END
                ")
                ->orderByDesc('assigned_at')
                ->get();
        }

        $query = Order::query()
            ->with([
                'rider.role',
                'user.role',
                'items.menuItem',
                'payments',
                'latestDeliveryTracking',
            ])
            ->where('order_type', Order::ORDER_TYPE_DELIVERY)
            ->where('rider_id', $riderId);

        if ($status !== null && $status !== '') {
            $query->where(function ($builder) use ($status) {
                if ($status === Delivery::STATUS_ASSIGNED) {
                    if ($this->hasOrderColumn('delivery_status')) {
                        $builder
                            ->where(function ($legacy) {
                            $legacy
                                    ->whereNull('delivery_status')
                                    ->orWhere('delivery_status', Delivery::STATUS_ASSIGNED);
                            })
                            ->where('payment_status', Order::PAYMENT_STATUS_PAID)
                            ->whereIn('status', [
                                Order::STATUS_READY_FOR_RIDER,
                                Order::STATUS_RIDER_READY,
                                Order::STATUS_READY,
                            ]);
                    } else {
                        $builder->whereIn('status', [
                            Order::STATUS_READY_FOR_RIDER,
                            Order::STATUS_RIDER_READY,
                            Order::STATUS_READY,
                        ])->where('payment_status', Order::PAYMENT_STATUS_PAID);
                    }
                    return;
                }

                if ($status === Delivery::STATUS_CANCELLED) {
                    $builder->where('status', Order::STATUS_CANCELLED);
                    return;
                }

                if ($status === Delivery::STATUS_DELIVERED) {
                    if ($this->hasOrderColumn('delivery_status')) {
                        $builder->where(function ($delivered) {
                            $delivered
                                ->where('delivery_status', Delivery::STATUS_DELIVERED)
                                ->orWhere('status', Order::STATUS_DELIVERED)
                                ->orWhere('status', Order::STATUS_COMPLETED);
                        })->whereNotNull('delivered_at');
                    } else {
                        $builder
                            ->whereIn('status', [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED])
                            ->whereNotNull('delivered_at');
                    }
                    return;
                }

                if ($this->hasOrderColumn('delivery_status')) {
                    $builder->where('delivery_status', $status);
                } else {
                    match ($status) {
                        Delivery::STATUS_ACCEPTED => $builder->whereIn('status', [
                            Order::STATUS_READY_FOR_RIDER,
                            Order::STATUS_RIDER_READY,
                            Order::STATUS_READY,
                        ]),
                        Delivery::STATUS_PICKED_UP,
                        Delivery::STATUS_ON_THE_WAY => $builder->where('status', Order::STATUS_OUT_FOR_DELIVERY),
                        default => $builder->whereRaw('1 = 0'),
                    };
                }
            });
        }

        if ($todayOnly) {
            $query->whereDate('created_at', now()->toDateString());
        }

        if ($search !== null && trim($search) !== '') {
            $search = trim($search);
            $query->where(function ($orderQuery) use ($search) {
                $orderQuery
                    ->where('order_number', 'ilike', "%{$search}%")
                    ->orWhere('guest_name', 'ilike', "%{$search}%")
                    ->orWhere('guest_phone', 'ilike', "%{$search}%")
                    ->orWhere('delivery_address', 'ilike', "%{$search}%")
                    ->orWhereHas('user', function ($userQuery) use ($search) {
                        $userQuery
                            ->where('name', 'ilike', "%{$search}%")
                            ->orWhere('phone', 'ilike', "%{$search}%");
                    });
            });
        }

        return $query
            ->orderByRaw("
                CASE
                    WHEN status = 'cancelled' THEN 6
                    WHEN " . $this->legacyAssignedSortExpression() . " THEN 1
                    WHEN " . $this->legacyAcceptedSortExpression() . " THEN 2
                    WHEN " . $this->legacyPickedUpSortExpression() . " THEN 3
                    WHEN " . $this->legacyOnTheWaySortExpression() . " THEN 4
                    WHEN " . $this->legacyDeliveredSortExpression() . " THEN 5
                    ELSE 7
                END
            ")
            ->orderByDesc('created_at')
            ->get()
            ->map(fn (Order $order) => $this->makeLegacyDelivery($order));
    }

    private function relations(): array
    {
        $relations = [
            'rider.role',
            'order.user.role',
            'order.items.menuItem',
            'order.payments',
        ];

        if (Schema::hasTable('delivery_trackings')) {
            $relations[] = 'order.latestDeliveryTracking';
        }

        return $relations;
    }

    private function deliveryForOrder(
        Order $order,
        int $riderId,
        bool $createIfMissing = false,
        bool $allowAvailableAssigned = false,
    ): ?Delivery
    {
        if (! $this->usesDeliveriesTable()) {
            if ((int) $order->rider_id !== $riderId && ! ($allowAvailableAssigned && $this->canViewAvailableDeliveryOrder($order))) {
                return null;
            }

            return $this->makeLegacyDelivery($order);
        }

        $delivery = $order->delivery()->with($this->relations())->first();

        if (! $delivery && $createIfMissing && ((int) $order->rider_id === $riderId || $order->rider_id === null && $order->order_type === Order::ORDER_TYPE_DELIVERY)) {
            $delivery = Delivery::query()->create([
                'order_id' => $order->id,
                'rider_id' => $order->rider_id ?: $riderId,
                'status' => $this->inferLegacyStatus($order),
                'assigned_at' => $this->orderDate($order, 'assigned_at') ?: $order->created_at,
                'accepted_at' => $this->orderDate($order, 'rider_accepted_at'),
                'picked_up_at' => $this->orderDate($order, 'picked_up_at'),
                'on_the_way_at' => $this->orderDate($order, 'on_the_way_at'),
                'delivered_at' => $this->orderDate($order, 'delivered_at'),
                'cancelled_at' => $order->cancelled_at,
                'estimated_delivery_time' => $this->orderDate($order, 'estimated_delivery_time'),
                'delivery_notes' => $this->orderValue($order, 'delivery_notes'),
                'proof_of_delivery_note' => $this->orderValue($order, 'proof_of_delivery_note'),
                'proof_of_delivery_photo_url' => $this->orderValue($order, 'proof_of_delivery_photo_url'),
                'proof_of_delivery_receiver_name' => $this->orderValue($order, 'proof_of_delivery_recipient'),
            ]);
        }

        if (! $delivery) {
            return null;
        }

        if ((int) $delivery->rider_id !== $riderId) {
            if (
                ($createIfMissing || $allowAvailableAssigned) &&
                $delivery->rider_id === null &&
                $this->canViewAvailableDelivery($delivery)
            ) {
                return $delivery->load($this->relations());
            }
            return null;
        }

        return $delivery->load($this->relations());
    }

    private function canViewAvailableDelivery(Delivery $delivery): bool
    {
        $status = (string) $delivery->status;

        return in_array($status, [
            Delivery::STATUS_ASSIGNED,
            'ready_for_pickup',
            Delivery::STATUS_ACCEPTED,
            Delivery::STATUS_PICKED_UP,
            Delivery::STATUS_ON_THE_WAY,
            Delivery::STATUS_DELIVERED,
        ], true)
            && $delivery->order
            && $this->canViewAvailableDeliveryOrder($delivery->order);
    }

    private function canViewAvailableDeliveryOrder(Order $order): bool
    {
        if ($order->order_type !== Order::ORDER_TYPE_DELIVERY) {
            return false;
        }

        if ($order->payment_status !== Order::PAYMENT_STATUS_PAID) {
            return false;
        }

        $deliveryStatus = $this->hasOrderColumn('delivery_status')
            ? (string) ($order->delivery_status ?? Delivery::STATUS_ASSIGNED)
            : Delivery::STATUS_ASSIGNED;

        if (! in_array($deliveryStatus, [
            Delivery::STATUS_ASSIGNED,
            'ready_for_pickup',
            Delivery::STATUS_ACCEPTED,
            Delivery::STATUS_PICKED_UP,
            Delivery::STATUS_ON_THE_WAY,
            Delivery::STATUS_DELIVERED,
        ], true)) {
            return false;
        }

        return in_array($order->status, [
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_RIDER_READY,
            Order::STATUS_READY,
            Order::STATUS_OUT_FOR_DELIVERY,
            Order::STATUS_COMPLETED,
            Order::STATUS_DELIVERED,
        ], true);
    }

    private function makeLegacyDelivery(Order $order): Delivery
    {
        $status = $this->inferLegacyStatus($order);
        $delivery = new Delivery([
            'id' => $order->id,
            'order_id' => $order->id,
            'rider_id' => $order->rider_id,
            'status' => $status,
            'assigned_at' => $this->orderDate($order, 'assigned_at') ?: $order->created_at,
            'accepted_at' => $this->orderDate($order, 'rider_accepted_at'),
            'picked_up_at' => $this->orderDate($order, 'picked_up_at'),
            'on_the_way_at' => $this->orderDate($order, 'on_the_way_at'),
            'delivered_at' => $this->orderDate($order, 'delivered_at') ?: $order->completed_at,
            'cancelled_at' => $order->cancelled_at,
            'estimated_delivery_time' => $this->orderDate($order, 'estimated_delivery_time'),
            'delivery_notes' => $this->orderValue($order, 'delivery_notes'),
            'proof_of_delivery_note' => $this->orderValue($order, 'proof_of_delivery_note'),
            'proof_of_delivery_photo_url' => $this->orderValue($order, 'proof_of_delivery_photo_url'),
            'proof_of_delivery_receiver_name' => $this->orderValue($order, 'proof_of_delivery_recipient'),
            'created_at' => $order->created_at,
            'updated_at' => $order->updated_at,
        ]);

        $delivery->exists = true;
        $delivery->setRelation('order', $order);
        $delivery->setRelation('rider', $order->rider);

        return $delivery;
    }

    private function inferLegacyStatus(Order $order): string
    {
        if ($order->cancelled_at || $order->status === Order::STATUS_CANCELLED) {
            return Delivery::STATUS_CANCELLED;
        }

        if ($this->hasOrderColumn('delivery_status')) {
            return match ($order->delivery_status) {
                Delivery::STATUS_ACCEPTED => Delivery::STATUS_ACCEPTED,
                Delivery::STATUS_PICKED_UP => Delivery::STATUS_PICKED_UP,
                Delivery::STATUS_ON_THE_WAY => Delivery::STATUS_ON_THE_WAY,
                Delivery::STATUS_DELIVERED => Delivery::STATUS_DELIVERED,
                default => Delivery::STATUS_ASSIGNED,
            };
        }

        return match ($order->status) {
            Order::STATUS_DELIVERED,
            Order::STATUS_COMPLETED => Delivery::STATUS_DELIVERED,
            Order::STATUS_CANCELLED => Delivery::STATUS_CANCELLED,
            Order::STATUS_OUT_FOR_DELIVERY => Delivery::STATUS_ON_THE_WAY,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_RIDER_READY,
            Order::STATUS_READY => Delivery::STATUS_ACCEPTED,
            default => Delivery::STATUS_ASSIGNED,
        };
    }

    private function assertOwnedDelivery(Delivery $delivery, int $riderId): void
    {
        if ((int) $delivery->rider_id !== $riderId) {
            abort(response()->json(['message' => 'This delivery is not assigned to you.'], Response::HTTP_FORBIDDEN));
        }

        if ($delivery->status === Delivery::STATUS_CANCELLED) {
            abort(response()->json(['message' => 'Cancelled deliveries cannot be updated.'], Response::HTTP_UNPROCESSABLE_ENTITY));
        }
    }

    private function isPaymentPickupValid(Order $order): bool
    {
        if ($order->payment_status === Order::PAYMENT_STATUS_PAID) {
            return true;
        }

        $latestPayment = $order->payments->sortByDesc('id')->first();

        return $latestPayment?->method === Payment::METHOD_CASH;
    }

    private function syncOrderSnapshot(Delivery $delivery, array $attributes = []): void
    {
        $delivery->order()->update(array_merge([
            'rider_id' => $delivery->rider_id,
            'delivery_status' => $delivery->status,
            'assigned_at' => $delivery->assigned_at,
            'rider_accepted_at' => $delivery->accepted_at,
            'picked_up_at' => $delivery->picked_up_at,
            'on_the_way_at' => $delivery->on_the_way_at,
            'delivered_at' => $delivery->delivered_at,
            'estimated_delivery_time' => $delivery->estimated_delivery_time,
            'delivery_notes' => $delivery->delivery_notes,
        ], $attributes));
    }

    private function logDeliveryAction(int $userId, int $orderId, string $action, array $meta = []): void
    {
        StaffLog::query()->create([
            'user_id' => $userId,
            'order_id' => $orderId,
            'action' => $action,
            'meta' => $meta,
        ]);
    }

    private function notifyCustomer(Order $order, string $type, string $title, string $message): void
    {
        if (! $order->user_id) {
            return;
        }

        CustomerNotification::query()->create([
            'user_id' => $order->user_id,
            'type' => $type,
            'title' => $title,
            'message' => $message,
        ]);
    }

    private function buildAlerts($deliveries): array
    {
        return $deliveries
            ->map(function (Delivery $delivery) {
                $messages = [];

                if ($delivery->status === Delivery::STATUS_ASSIGNED) {
                    $messages[] = [
                        'type' => 'new_delivery_assigned',
                        'order_id' => $delivery->order_id,
                        'message' => "New delivery assigned for order {$delivery->order?->order_number}.",
                    ];
                }

                if (
                    in_array($delivery->order?->status, [Order::STATUS_READY_FOR_RIDER, Order::STATUS_RIDER_READY, Order::STATUS_READY], true) &&
                    $delivery->status === Delivery::STATUS_ACCEPTED
                ) {
                    $messages[] = [
                        'type' => 'order_ready_for_pickup',
                        'order_id' => $delivery->order_id,
                        'message' => "Order {$delivery->order?->order_number} is ready for pickup.",
                    ];
                }

                if ($delivery->status === Delivery::STATUS_CANCELLED) {
                    $messages[] = [
                        'type' => 'delivery_cancelled',
                        'order_id' => $delivery->order_id,
                        'message' => "Order {$delivery->order?->order_number} has been cancelled.",
                    ];
                }

                if ($delivery->estimated_delivery_time && $delivery->status === Delivery::STATUS_ON_THE_WAY && $delivery->estimated_delivery_time->isPast()) {
                    $messages[] = [
                        'type' => 'delivery_overdue',
                        'order_id' => $delivery->order_id,
                        'message' => "Order {$delivery->order?->order_number} is overdue.",
                    ];
                }

                return $messages;
            })
            ->flatten(1)
            ->values()
            ->all();
    }

    private function usesDeliveriesTable(): bool
    {
        return Schema::hasTable('deliveries');
    }

    private function hasOrderColumn(string $column): bool
    {
        if ($this->orderColumns === null) {
            $this->orderColumns = Schema::getColumnListing('orders');
        }

        return in_array($column, $this->orderColumns, true);
    }

    private function orderValue(Order $order, string $column)
    {
        return $this->hasOrderColumn($column) ? $order->{$column} : null;
    }

    private function orderDate(Order $order, string $column)
    {
        return $this->hasOrderColumn($column) ? $order->{$column} : null;
    }

    private function legacyAssignedSortExpression(): string
    {
        return $this->hasOrderColumn('delivery_status')
            ? "COALESCE(delivery_status, 'assigned') = 'assigned'"
            : "status IN ('pending', 'paid', 'preparing')";
    }

    private function legacyAcceptedSortExpression(): string
    {
        return $this->hasOrderColumn('delivery_status')
            ? "delivery_status = 'accepted'"
            : "status IN ('ready_for_rider', 'rider_ready', 'ready')";
    }

    private function legacyPickedUpSortExpression(): string
    {
        return $this->hasOrderColumn('delivery_status')
            ? "delivery_status = 'picked_up'"
            : "1 = 0";
    }

    private function legacyOnTheWaySortExpression(): string
    {
        return $this->hasOrderColumn('delivery_status')
            ? "delivery_status = 'on_the_way'"
            : "status = 'out_for_delivery'";
    }

    private function legacyDeliveredSortExpression(): string
    {
        return $this->hasOrderColumn('delivery_status')
            ? "delivery_status = 'delivered' OR status IN ('delivered', 'completed')"
            : "status IN ('delivered', 'completed')";
    }
}
