<?php

namespace App\Http\Resources;

use App\Models\Delivery;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DeliveryOrderResource extends JsonResource
{
    public static $wrap = null;

    public function toArray(Request $request): array
    {
        $order = $this->order;
        $latestPayment = $order?->payments?->sortByDesc('id')->first();
        $proofNote = $this->delivery_proof_note ?: $this->proof_of_delivery_note;
        $proofPhotoUrl = $this->delivery_proof_photo_url ?: $this->proof_of_delivery_photo_url;
        $receiverName = $this->delivered_receiver_name ?: $this->proof_of_delivery_receiver_name;

        return [
            'delivery_id' => $this->id,
            'id' => $order?->id,
            'order_number' => $order?->order_number,
            'customer_name' => $order?->guest_name ?: $order?->pickup_name ?: $order?->user?->name,
            'customer_phone' => $order?->guest_phone ?: $order?->user?->phone,
            'delivery_address' => $order?->delivery_address,
            'order_total' => (float) ($order?->total ?? 0),
            'subtotal' => (float) ($order?->subtotal ?? 0),
            'delivery_fee' => (float) ($order?->delivery_fee ?? 0),
            'payment_status' => $order?->payment_status,
            'payment_method' => $latestPayment?->method,
            'payment_reference' => $latestPayment?->reference_number,
            'is_cod' => $latestPayment?->method === Payment::METHOD_CASH,
            'order_status' => $order?->status,
            'delivery_status' => $this->status,
            'assigned_time' => optional($this->assigned_at)->toISOString(),
            'accepted_at' => optional($this->accepted_at)->toISOString(),
            'picked_up_at' => optional($this->picked_up_at)->toISOString(),
            'on_the_way_at' => optional($this->on_the_way_at)->toISOString(),
            'delivered_at' => optional($this->delivered_at)->toISOString(),
            'cancelled_at' => optional($this->cancelled_at)->toISOString(),
            'estimated_delivery_time' => optional($this->estimated_delivery_time)->toISOString(),
            'special_delivery_notes' => $order?->special_delivery_notes ?: $order?->notes,
            'delivery_notes' => $this->delivery_notes,
            'order_notes' => $order?->notes,
            'assigned_rider' => $this->whenLoaded('rider', function () {
                return $this->rider ? [
                    'id' => $this->rider->id,
                    'name' => $this->rider->name,
                    'phone' => $this->rider->phone,
                    'email' => $this->rider->email,
                ] : null;
            }),
            'customer' => [
                'id' => $order?->user?->id,
                'name' => $order?->guest_name ?: $order?->pickup_name ?: $order?->user?->name,
                'phone' => $order?->guest_phone ?: $order?->user?->phone,
                'address' => $order?->delivery_address,
            ],
            'items' => $order?->items?->map(fn ($item) => [
                'id' => $item->id,
                'item_name' => $item->item_name,
                'quantity' => $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'line_total' => (float) $item->line_total,
                'notes' => $item->notes,
            ])->values()->all() ?? [],
            'proof_of_delivery' => [
                'note' => $proofNote,
                'photo_url' => $proofPhotoUrl,
                'receiver_name' => $receiverName,
            ],
            'timeline' => $this->timeline(),
            'is_ready_for_pickup' => in_array($order?->status, [
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_RIDER_READY,
                Order::STATUS_READY,
            ], true),
            'can_accept' => in_array($this->status, [
                    Delivery::STATUS_ASSIGNED,
                    'ready_for_pickup',
                ], true)
                && $order?->payment_status === Order::PAYMENT_STATUS_PAID
                && in_array($order?->status, [
                    Order::STATUS_READY_FOR_RIDER,
                    Order::STATUS_RIDER_READY,
                    Order::STATUS_READY,
                ], true),
            'can_pick_up' => $this->status === Delivery::STATUS_ACCEPTED
                && in_array($order?->status, [
                    Order::STATUS_READY_FOR_RIDER,
                    Order::STATUS_RIDER_READY,
                    Order::STATUS_READY,
                ], true),
            'can_mark_on_the_way' => $this->status === Delivery::STATUS_PICKED_UP,
            'can_mark_delivered' => $this->status === Delivery::STATUS_ON_THE_WAY,
        ];
    }

    private function timeline(): array
    {
        $stops = [
            ['status' => Delivery::STATUS_ASSIGNED, 'label' => 'Assigned', 'timestamp' => optional($this->assigned_at)->toISOString()],
            ['status' => Delivery::STATUS_ACCEPTED, 'label' => 'Accepted', 'timestamp' => optional($this->accepted_at)->toISOString()],
            ['status' => Delivery::STATUS_PICKED_UP, 'label' => 'Picked Up', 'timestamp' => optional($this->picked_up_at)->toISOString()],
            ['status' => Delivery::STATUS_ON_THE_WAY, 'label' => 'On the Way', 'timestamp' => optional($this->on_the_way_at)->toISOString()],
            ['status' => Delivery::STATUS_DELIVERED, 'label' => 'Delivered', 'timestamp' => optional($this->delivered_at)->toISOString()],
            ['status' => Delivery::STATUS_CANCELLED, 'label' => 'Cancelled', 'timestamp' => optional($this->cancelled_at)->toISOString()],
        ];

        return array_values(array_filter($stops, fn (array $stop) => $stop['timestamp'] !== null || $stop['status'] === $this->status));
    }
}
