<?php

namespace App\Http\Controllers;

use App\Http\Requests\Barista\IndexBaristaOrdersRequest;
use App\Http\Requests\Barista\UpdateOrderItemNotesRequest;
use App\Http\Requests\Barista\UpdateOrderItemStatusRequest;
use App\Http\Resources\BaristaOrderResource;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\StaffLog;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class BaristaController extends Controller
{
    public function dashboard()
    {
        $orders = $this->baseQuery()->get();
        $items = $orders->flatMap->items;
        $completedToday = $orders->filter(
            fn (Order $order) => optional($order->preparation_completed_at)?->toDateString() === now()->toDateString()
        );

        $averagePreparationMinutes = (int) round(
            $completedToday
                ->filter(fn (Order $order) => $order->preparation_started_at && $order->preparation_completed_at)
                ->avg(fn (Order $order) => $order->preparation_started_at->diffInMinutes($order->preparation_completed_at)) ?? 0
        );

        return response()->json([
            'summary' => [
                'total_pending_items' => $items->where('preparation_status', OrderItem::PREPARATION_STATUS_PENDING)->count(),
                'items_currently_preparing' => $items->where('preparation_status', OrderItem::PREPARATION_STATUS_PREPARING)->count(),
                'completed_items_today' => $items->filter(
                    fn (OrderItem $item) => optional($item->preparation_completed_at)?->toDateString() === now()->toDateString()
                )->count(),
                'new_orders_waiting' => $orders->where('preparation_status', Order::PREPARATION_STATUS_PENDING)->count(),
                'average_preparation_time_minutes' => $averagePreparationMinutes,
            ],
            'alerts' => $this->alertsFor($orders),
            'generated_at' => now()->toISOString(),
        ]);
    }

    public function index(IndexBaristaOrdersRequest $request)
    {
        $validated = $request->validated();
        $query = $this->baseQuery();

        if (! empty($validated['status'])) {
            $query->where('preparation_status', $validated['status']);
        }

        if (! empty($validated['order_type'])) {
            $query->where('order_type', $validated['order_type']);
        }

        if (filter_var($validated['priority'] ?? false, FILTER_VALIDATE_BOOLEAN)) {
            $query->whereHas('items', fn ($builder) => $builder->where('is_priority', true));
        }

        if (! empty($validated['search'])) {
            $search = trim((string) $validated['search']);
            $query->where(function ($builder) use ($search) {
                $builder
                    ->where('order_number', 'ilike', "%{$search}%")
                    ->orWhere('guest_name', 'ilike', "%{$search}%")
                    ->orWhere('pickup_name', 'ilike', "%{$search}%")
                    ->orWhereHas('user', fn ($user) => $user->where('name', 'ilike', "%{$search}%"))
                    ->orWhereHas('items', fn ($items) => $items->where('item_name', 'ilike', "%{$search}%"));
            });
        }

        $orders = $query
            ->orderByRaw("
                CASE preparation_status
                    WHEN 'pending' THEN 1
                    WHEN 'preparing' THEN 2
                    WHEN 'ready' THEN 3
                    ELSE 4
                END
            ")
            ->orderBy('ordered_at')
            ->get();

        return response()->json([
            'orders' => $orders->map(fn (Order $order) => (new BaristaOrderResource($order))->resolve()),
            'generated_at' => now()->toISOString(),
        ]);
    }

    public function show(Order $order)
    {
        return new BaristaOrderResource($order->load($this->relations()));
    }

    public function updateItemStatus(UpdateOrderItemStatusRequest $request, OrderItem $orderItem)
    {
        $validated = $request->validated();
        $current = $orderItem->preparation_status;
        $next = $validated['status'];

        if (! $this->isValidTransition($current, $next)) {
            return response()->json([
                'message' => "Invalid item preparation transition: {$current} -> {$next}.",
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        DB::transaction(function () use ($orderItem, $next, $request) {
            $updates = ['preparation_status' => $next];

            if ($next === OrderItem::PREPARATION_STATUS_PREPARING) {
                $updates['preparation_started_at'] = now();
            }

            if ($next === OrderItem::PREPARATION_STATUS_READY) {
                $updates['preparation_completed_at'] = now();
            }

            $orderItem->update($updates);
            $this->syncOrderPreparationState($orderItem->order()->firstOrFail(), $request->user()->id);
        });

        return response()->json(
            $orderItem->fresh(['order.items', 'menuItem'])
        );
    }

    public function markOrderReady(Request $request, Order $order)
    {
        $order->load('items');

        $incomplete = $order->items->contains(
            fn (OrderItem $item) => ! in_array($item->preparation_status, [
                OrderItem::PREPARATION_STATUS_READY,
                OrderItem::PREPARATION_STATUS_CANCELLED,
            ], true)
        );

        if ($incomplete) {
            return response()->json([
                'message' => 'All required items must be ready before the order can be marked ready.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $this->syncOrderPreparationState($order, $request->user()->id, forceReady: true);

        return new BaristaOrderResource($order->fresh($this->relations()));
    }

    public function updateItemNotes(UpdateOrderItemNotesRequest $request, OrderItem $orderItem)
    {
        $orderItem->update([
            'preparation_notes' => $request->validated('preparation_notes'),
        ]);

        return response()->json($orderItem->fresh(['order', 'menuItem']));
    }

    private function baseQuery()
    {
        return Order::query()
            ->with($this->relations())
            ->whereIn('status', [
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
                Order::STATUS_READY,
            ])
            ->where('payment_status', Order::PAYMENT_STATUS_PAID);
    }

    private function relations(): array
    {
        return [
            'user.role',
            'items.menuItem',
            'payments',
        ];
    }

    private function isValidTransition(?string $current, string $next): bool
    {
        $current = $current ?: OrderItem::PREPARATION_STATUS_PENDING;

        return match ($current) {
            OrderItem::PREPARATION_STATUS_PENDING => in_array($next, [
                OrderItem::PREPARATION_STATUS_PREPARING,
                OrderItem::PREPARATION_STATUS_CANCELLED,
            ], true),
            OrderItem::PREPARATION_STATUS_PREPARING => in_array($next, [
                OrderItem::PREPARATION_STATUS_READY,
                OrderItem::PREPARATION_STATUS_CANCELLED,
            ], true),
            OrderItem::PREPARATION_STATUS_READY => false,
            OrderItem::PREPARATION_STATUS_CANCELLED => false,
            default => false,
        };
    }

    private function syncOrderPreparationState(Order $order, int $userId, bool $forceReady = false): void
    {
        $order->loadMissing('items');
        $items = $order->items;

        $allReady = $items->isNotEmpty() && $items->every(
            fn (OrderItem $item) => in_array($item->preparation_status, [
                OrderItem::PREPARATION_STATUS_READY,
                OrderItem::PREPARATION_STATUS_CANCELLED,
            ], true)
        );

        $anyPreparing = $items->contains(
            fn (OrderItem $item) => $item->preparation_status === OrderItem::PREPARATION_STATUS_PREPARING
        );

        $payload = [];

        if ($allReady || $forceReady) {
            $payload['preparation_status'] = Order::PREPARATION_STATUS_READY;
            $payload['preparation_completed_at'] = now();
            $payload['status'] = Order::STATUS_READY;
        } elseif ($anyPreparing) {
            $payload['preparation_status'] = Order::PREPARATION_STATUS_PREPARING;
            $payload['preparation_started_at'] = $order->preparation_started_at ?: now();
            $payload['status'] = Order::STATUS_PREPARING;
        } else {
            $payload['preparation_status'] = Order::PREPARATION_STATUS_PENDING;
        }

        $order->update($payload);

        StaffLog::query()->create([
            'user_id' => $userId,
            'order_id' => $order->id,
            'action' => 'barista_preparation_updated',
            'meta' => [
                'preparation_status' => $order->fresh()->preparation_status,
            ],
        ]);
    }

    private function alertsFor($orders): array
    {
        return $orders
            ->map(function (Order $order) {
                $alerts = [];
                $waitMinutes = ($order->ordered_at ?? $order->created_at)?->diffInMinutes(now()) ?? 0;

                if ($order->preparation_status === Order::PREPARATION_STATUS_PENDING) {
                    $alerts[] = [
                        'type' => 'new_order_received',
                        'order_id' => $order->id,
                        'message' => "New order {$order->order_number} is waiting in the queue.",
                    ];
                }

                if ($waitMinutes >= 20 && $order->preparation_status !== Order::PREPARATION_STATUS_READY) {
                    $alerts[] = [
                        'type' => 'long_waiting_order',
                        'order_id' => $order->id,
                        'message' => "Order {$order->order_number} has been waiting {$waitMinutes} minutes.",
                    ];
                }

                if ($order->items->contains(fn (OrderItem $item) => (bool) ($item->is_priority ?? false))) {
                    $alerts[] = [
                        'type' => 'urgent_item',
                        'order_id' => $order->id,
                        'message' => "Order {$order->order_number} contains a priority item.",
                    ];
                }

                return $alerts;
            })
            ->flatten(1)
            ->values()
            ->all();
    }
}
