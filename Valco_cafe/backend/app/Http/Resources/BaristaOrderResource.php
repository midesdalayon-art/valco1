<?php

namespace App\Http\Resources;

use App\Models\Order;
use App\Models\OrderItem;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BaristaOrderResource extends JsonResource
{
    public static $wrap = null;

    public function toArray(Request $request): array
    {
        $items = $this->items ?? collect();
        $customerName = $this->guest_name ?: $this->pickup_name ?: $this->user?->name ?: 'Guest';
        $preparationStatus = $this->preparation_status ?: $this->derivedPreparationStatus();

        return [
            'id' => $this->id,
            'order_number' => $this->order_number,
            'customer_name' => $customerName,
            'guest_label' => $this->user_id ? null : 'Guest',
            'order_type' => $this->order_type,
            'table_number' => $this->queue_number,
            'status' => $this->status,
            'payment_status' => $this->payment_status,
            'order_time' => optional($this->ordered_at ?? $this->created_at)->toISOString(),
            'estimated_preparation_time' => $this->estimatedPreparationMinutes(),
            'special_requests' => $this->notes,
            'preparation_status' => $preparationStatus,
            'preparation_started_at' => optional($this->preparation_started_at)->toISOString(),
            'preparation_completed_at' => optional($this->preparation_completed_at)->toISOString(),
            'queue_status_label' => $this->queueStatusLabel(),
            'is_priority' => $items->contains(fn (OrderItem $item) => (bool) ($item->is_priority ?? false)),
            'items' => OrderItemResource::collection($items),
            'status_timeline' => [
                [
                    'status' => 'pending',
                    'label' => 'Pending',
                    'timestamp' => optional($this->ordered_at ?? $this->created_at)->toISOString(),
                ],
                [
                    'status' => 'preparing',
                    'label' => 'Preparing',
                    'timestamp' => optional($this->preparation_started_at)->toISOString(),
                ],
                [
                    'status' => 'ready',
                    'label' => 'Ready',
                    'timestamp' => optional($this->preparation_completed_at)->toISOString(),
                ],
            ],
        ];
    }

    private function derivedPreparationStatus(): string
    {
        $items = $this->items ?? collect();

        if ($items->isEmpty()) {
            return Order::PREPARATION_STATUS_PENDING;
        }

        if ($items->every(fn (OrderItem $item) => $item->preparation_status === OrderItem::PREPARATION_STATUS_READY)) {
            return Order::PREPARATION_STATUS_READY;
        }

        if ($items->contains(fn (OrderItem $item) => $item->preparation_status === OrderItem::PREPARATION_STATUS_PREPARING)) {
            return Order::PREPARATION_STATUS_PREPARING;
        }

        return Order::PREPARATION_STATUS_PENDING;
    }

    private function estimatedPreparationMinutes(): int
    {
        $items = $this->items ?? collect();
        $quantity = (int) $items->sum('quantity');

        return max(5, $quantity * 4);
    }

    private function queueStatusLabel(): string
    {
        return match ($this->order_type) {
            Order::ORDER_TYPE_DINE_IN => 'ready_to_serve',
            default => 'ready_for_pickup',
        };
    }
}
