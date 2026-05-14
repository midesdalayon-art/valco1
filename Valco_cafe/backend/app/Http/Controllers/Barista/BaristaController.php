<?php

namespace App\Http\Controllers\Barista;

use App\Http\Controllers\Concerns\ExecutesDatabaseTransactions;
use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Setting;
use App\Support\OrderWorkflow;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Symfony\Component\HttpFoundation\Response;

class BaristaController extends Controller
{
    use ExecutesDatabaseTransactions;

    public function dashboard(Request $request)
    {
        Gate::authorize('viewAny', Order::class);

        $today = now()->toDateString();
        $baseQuery = $this->baristaOrdersQuery();

        return response()->json([
            'pending_count' => $this->applyQueueStatusFilter(
                clone $baseQuery,
                'pending',
            )->count(),
            'in_progress_count' => $this->applyQueueStatusFilter(
                clone $baseQuery,
                'in_progress',
            )->count(),
            'ready_count' => $this->applyQueueStatusFilter(
                clone $baseQuery,
                'ready',
            )->count(),
            'completed_today' => Order::query()
                ->where('status', Order::STATUS_COMPLETED)
                ->whereDate('completed_at', $today)
                ->count(),
            'shift_date' => $today,
        ]);
    }

    public function queue(Request $request)
    {
        Gate::authorize('viewAny', Order::class);

        $validated = $request->validate([
            'status' => ['nullable', 'in:pending,in_progress,ready,completed'],
        ]);

        $query = $this->baristaOrdersQuery()->with($this->orderRelations());
        $status = $validated['status'] ?? null;
        $this->applyQueueStatusFilter($query, $status);

        $orders = $query
            ->orderBy('created_at')
            ->get()
            ->map(fn (Order $order) => $this->serializeOrder($order))
            ->values();

        return response()->json([
            'orders' => $orders,
        ]);
    }

    public function notificationSettings(Request $request)
    {
        Gate::authorize('viewAny', Order::class);

        $setting = Setting::query()->first();

        return response()->json([
            'source' => $setting?->notification_sound_source ?? 'default',
            'preset' => $setting?->notification_sound_preset ?? 'bell',
            'custom_url' => $setting?->notification_sound_url,
        ]);
    }

    public function showOrder(Request $request, int $id)
    {
        $order = $this->baristaOrdersQuery()
            ->with($this->orderRelations())
            ->find($id);

        if (! $order) {
            return response()->json(['message' => 'Order not found.'], Response::HTTP_NOT_FOUND);
        }

        Gate::authorize('view', $order);

        return response()->json($this->serializeOrder($order, includeDetails: true));
    }

    public function updateOrderStatus(Request $request, int $id)
    {
        $order = $this->baristaOrdersQuery()
            ->with($this->orderRelations())
            ->find($id);

        if (! $order) {
            return response()->json(['message' => 'Order not found.'], Response::HTTP_NOT_FOUND);
        }

        Gate::authorize('update', $order);

        $validated = $request->validate([
            'status' => ['required', 'in:preparing,in_preparation,ready'],
        ]);

        $status = OrderWorkflow::normalizeStatus($validated['status']);
        $user = $request->user();

        $updatedOrder = $this->runDatabaseTransaction(function () use ($id, $status, $user) {
            $lockedOrder = Order::query()
                ->with($this->orderRelations())
                ->lockForUpdate()
                ->find($id);

            if (! $lockedOrder) {
                abort(response()->json(['message' => 'Order not found.'], Response::HTTP_NOT_FOUND));
            }

            Gate::authorize('update', $lockedOrder);

            $currentStatus = $lockedOrder->status;
            $lockedOrder->update([
                ...$this->orderStatusPayload($lockedOrder, $status),
                'barista_id' => $user?->id,
            ]);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => $lockedOrder->status,
                'changed_by' => $user?->id,
                'role' => OrderWorkflow::ROLE_BARISTA,
                'remarks' => $status === Order::STATUS_READY
                    ? 'Barista marked order ready.'
                    : 'Barista started preparation.',
            ]);

            return $lockedOrder->fresh($this->orderRelations());
        }, 'The order update could not be completed. No changes were saved.');

        return response()->json(
            $this->serializeOrder($updatedOrder, includeDetails: true)
        );
    }

    public function markItemReady(Request $request, int $id)
    {
        return response()->json([
            'message' => 'Item-level preparation toggles are not part of the cashier-barista status workflow.',
        ], Response::HTTP_GONE);
    }

    private function baristaOrdersQuery()
    {
        return Order::query();
    }

    private function orderRelations(): array
    {
        return [
            'items.menuItem',
        ];
    }

    private function serializeOrder(Order $order, bool $includeDetails = false): array
    {
        return [
            'id' => $order->id,
            'order_number' => $order->order_number,
            'status' => $this->mapOrderStatus($order),
            'raw_status' => $order->status,
            'payment_status' => $order->payment_status,
            'preparation_status' => $order->preparationStatus(),
            'customer_name' => $order->customer_name ?: $order->guest_name ?: $order->pickup_name ?: $order->user?->name,
            'customer_phone' => $order->customer_phone ?: $order->guest_phone,
            'customer_notes' => $order->customer_notes ?: $order->notes,
            'source' => $order->source,
            'type' => $order->order_type,
            'special_instructions' => $order->customer_notes ?: $order->notes,
            'created_at' => optional($order->ordered_at ?? $order->created_at)?->toISOString(),
            'preparation_started_at' => optional($order->preparation_started_at)->toISOString(),
            'prepared_at' => optional($order->prepared_at)->toISOString(),
            'completed_at' => optional($order->completed_at)->toISOString(),
            'items' => $order->items
                ->map(fn (OrderItem $item) => $this->serializeItem($item, includeDetails: $includeDetails))
                ->values()
                ->all(),
        ];
    }

    private function serializeItem(OrderItem $item, bool $includeDetails = false): array
    {
        return [
            'id' => $item->id,
            'name' => $item->menuItem?->name ?: $item->item_name,
            'quantity' => (int) $item->quantity,
            'notes' => $item->notes,
            'is_ready' => false,
            'menu_item_name' => $item->menuItem?->name ?: $item->item_name,
            'modifications' => $includeDetails
                ? array_values(array_filter([
                    $item->preparation_notes,
                ]))
                : [],
        ];
    }

    private function mapOrderStatus(Order $order): string
    {
        return match ($order->status) {
            Order::STATUS_PAID => Order::STATUS_PAID,
            Order::STATUS_PREPARING => Order::STATUS_PREPARING,
            Order::STATUS_READY_FOR_HANDOFF,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_READY => Order::STATUS_READY,
            Order::STATUS_COMPLETED => Order::STATUS_COMPLETED,
            default => Order::STATUS_PENDING,
        };
    }

    private function applyQueueStatusFilter($query, ?string $status)
    {
        return match ($status) {
            'pending' => $query->whereIn('status', [
                Order::STATUS_PAID,
            ]),
            'in_progress' => $query->whereIn('status', [
                Order::STATUS_PREPARING,
            ]),
            'ready' => $query->whereIn('status', [
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_READY,
            ]),
            'completed' => $query->whereIn('status', [
                Order::STATUS_OUT_FOR_DELIVERY,
                Order::STATUS_COMPLETED,
                Order::STATUS_DELIVERED,
            ]),
            default => $query->whereIn('status', [
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_READY,
                Order::STATUS_OUT_FOR_DELIVERY,
                Order::STATUS_COMPLETED,
                Order::STATUS_DELIVERED,
            ]),
        };
    }

    private function orderStatusPayload(Order $order, string $status): array
    {
        return match ($status) {
            Order::STATUS_PREPARING => [
                'status' => Order::STATUS_PREPARING,
                'preparation_started_at' => now(),
                'prepared_at' => null,
            ],
            Order::STATUS_READY => [
                'status' => Order::STATUS_READY,
                'preparation_started_at' => $order->preparation_started_at ?? now(),
                'prepared_at' => now(),
            ],
        };
    }
}
