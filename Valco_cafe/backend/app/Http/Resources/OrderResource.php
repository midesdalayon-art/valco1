<?php

namespace App\Http\Resources;

use App\Models\Order;
use App\Support\OrderWorkflow;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderResource extends JsonResource
{
    public static $wrap = null;

    public function toArray(Request $request): array
    {
        $latestPayment = $this->payments
            ? $this->payments->sortByDesc('id')->first()
            : null;
        $delivery = $this->resource->relationLoaded('delivery')
            ? $this->delivery
            : null;
        $lockOwner = $this->resource->relationLoaded('lockedBy')
            ? $this->lockedBy
            : null;
        $lockExpiresAt = $this->cashierLockExpiresAt();
        $isLocked = $this->hasActiveCashierLock();
        $currentUser = $request->user();
        $isLockedByCurrentUser = $currentUser !== null && $this->isLockedByUser($currentUser->id);
        $deliveryProofNote = $delivery?->delivery_proof_note ?? $delivery?->proof_of_delivery_note;
        $deliveryProofPhotoUrl = $delivery?->delivery_proof_photo_url ?? $delivery?->proof_of_delivery_photo_url;
        $deliveryReceiverName = $delivery?->delivered_receiver_name ?? $delivery?->proof_of_delivery_receiver_name;
        $timeline = $delivery
            ? [
                ['status' => 'assigned', 'label' => 'Assigned', 'timestamp' => optional($delivery->assigned_at)->toISOString()],
                ['status' => 'accepted', 'label' => 'Accepted', 'timestamp' => optional($delivery->accepted_at)->toISOString()],
                ['status' => 'picked_up', 'label' => 'Picked Up', 'timestamp' => optional($delivery->picked_up_at)->toISOString()],
                ['status' => 'on_the_way', 'label' => 'On the Way', 'timestamp' => optional($delivery->on_the_way_at)->toISOString()],
                ['status' => 'delivered', 'label' => 'Delivered', 'timestamp' => optional($delivery->delivered_at)->toISOString()],
                ['status' => 'cancelled', 'label' => 'Cancelled', 'timestamp' => optional($delivery->cancelled_at)->toISOString()],
            ]
            : [];

        return [
            'id' => $this->id,
            'order_number' => $this->order_number,
            'queue_number' => $this->queue_number,
            'user_id' => $this->user_id,
            'rider_id' => $this->rider_id,
            'handled_by_user_id' => $this->handled_by_user_id,
            'cashier_id' => $this->cashier_id,
            'barista_id' => $this->barista_id,
            'delivery_rider_id' => $this->delivery_rider_id,
            'locked_by' => $isLocked ? $this->locked_by : null,
            'locked_at' => $isLocked ? optional($this->locked_at)->toISOString() : null,
            'lock_expires_at' => $isLocked ? optional($lockExpiresAt)->toISOString() : null,
            'is_locked' => $isLocked,
            'is_locked_by_current_user' => $isLockedByCurrentUser,
            'customer_name' => $this->customer_name
                ?: $this->guest_name
                ?: $this->pickup_name
                ?: $this->user?->name,
            'customer_phone' => $this->customer_phone ?: $this->guest_phone,
            'customer_notes' => $this->customer_notes ?: $this->notes,
            'guest_name' => $this->guest_name,
            'guest_phone' => $this->guest_phone,
            'pickup_name' => $this->pickup_name,
            'delivery_address' => $this->delivery_address,
            'source' => $this->source,
            'order_type' => $this->order_type,
            'fulfillment_type' => $this->order_type,
            'notes' => $this->customer_notes ?: $this->notes,
            'delivery_status' => $delivery ? $delivery->status : $this->delivery_status,
            'assigned_at' => optional($delivery?->assigned_at ?? $this->assigned_at)->toISOString(),
            'accepted_at' => optional($delivery?->accepted_at ?? $this->rider_accepted_at)->toISOString(),
            'picked_up_at' => optional($delivery?->picked_up_at ?? $this->picked_up_at)->toISOString(),
            'on_the_way_at' => optional($delivery?->on_the_way_at ?? $this->on_the_way_at)->toISOString(),
            'delivered_at' => optional($delivery?->delivered_at ?? $this->delivered_at)->toISOString(),
            'estimated_delivery_time' => optional($delivery?->estimated_delivery_time ?? $this->estimated_delivery_time)->toISOString(),
            'delivery_notes' => $delivery?->delivery_notes ?? $this->delivery_notes,
            'proof_of_delivery' => $delivery ? [
                'note' => $deliveryProofNote,
                'photo_url' => $deliveryProofPhotoUrl,
                'receiver_name' => $deliveryReceiverName,
                'delivered_at' => optional($delivery->delivered_at)->toISOString(),
            ] : (($this->delivery_proof_note || $this->delivery_proof_photo_url || $this->delivered_receiver_name || $this->proof_of_delivery_note || $this->proof_of_delivery_photo_url || $this->proof_of_delivery_recipient) ? [
                'note' => $this->delivery_proof_note ?: $this->proof_of_delivery_note,
                'photo_url' => $this->delivery_proof_photo_url ?: $this->proof_of_delivery_photo_url,
                'receiver_name' => $this->delivered_receiver_name ?: $this->proof_of_delivery_recipient,
                'delivered_at' => optional($this->delivered_at)->toISOString(),
            ] : null),
            'delivery_timeline' => array_values(array_filter($timeline, fn (array $item) => $item['timestamp'] !== null)),
            'status' => $this->status,
            'order_status' => $this->status,
            'workflow_status' => OrderWorkflow::publicStatus($this->status),
            'workflow_status_label' => OrderWorkflow::publicLabel($this->status),
            'preparation_status' => $this->preparationStatus(),
            'preparation_started_at' => optional($this->preparation_started_at)->toISOString(),
            'prepared_at' => optional($this->prepared_at)->toISOString(),
            'payment_status' => $this->payment_status,
            'subtotal' => (float) $this->subtotal,
            'delivery_fee' => (float) $this->delivery_fee,
            'total' => (float) $this->total,
            'ordered_at' => optional($this->ordered_at)->toISOString(),
            'created_at' => optional($this->created_at)->toISOString(),
            'completed_at' => optional($this->completed_at)->toISOString(),
            'cancelled_at' => optional($this->cancelled_at)->toISOString(),
            'payment_method' => $latestPayment?->method,
            'payment_reference' => $latestPayment?->reference_number,
            'payment_amount' => $latestPayment !== null
                ? (float) $latestPayment->amount
                : null,
            'payment_change_amount' => $latestPayment?->change_amount !== null
                ? (float) $latestPayment->change_amount
                : null,
            'user' => $this->whenLoaded('user', function () {
                return [
                    'id' => $this->user?->id,
                    'name' => $this->user?->name,
                    'email' => $this->user?->email,
                    'phone' => $this->user?->phone,
                ];
            }),
            'rider' => $this->whenLoaded('rider', function () {
                return [
                    'id' => $this->rider?->id,
                    'name' => $this->rider?->name,
                    'email' => $this->rider?->email,
                    'phone' => $this->rider?->phone,
                ];
            }),
            'delivery' => $this->whenLoaded('delivery', function () {
                return $this->delivery?->only([
                    'id',
                    'status',
                    'assigned_at',
                    'accepted_at',
                    'picked_up_at',
                    'on_the_way_at',
                    'delivered_at',
                    'cancelled_at',
                    'estimated_delivery_time',
                    'delivery_notes',
                ]);
            }),
            'handled_by' => $this->whenLoaded('handledBy', function () {
                return [
                    'id' => $this->handledBy?->id,
                    'name' => $this->handledBy?->name,
                    'email' => $this->handledBy?->email,
                    'phone' => $this->handledBy?->phone,
                ];
            }),
            'cashier' => $this->whenLoaded('cashier', fn () => [
                'id' => $this->cashier?->id,
                'name' => $this->cashier?->name,
                'email' => $this->cashier?->email,
                'phone' => $this->cashier?->phone,
            ]),
            'barista' => $this->whenLoaded('barista', fn () => [
                'id' => $this->barista?->id,
                'name' => $this->barista?->name,
                'email' => $this->barista?->email,
                'phone' => $this->barista?->phone,
            ]),
            'delivery_rider' => $this->whenLoaded('deliveryRider', fn () => [
                'id' => $this->deliveryRider?->id,
                'name' => $this->deliveryRider?->name,
                'email' => $this->deliveryRider?->email,
                'phone' => $this->deliveryRider?->phone,
            ]),
            'locked_by_user' => $this->whenLoaded('lockedBy', function () use ($lockOwner) {
                return [
                    'id' => $lockOwner?->id,
                    'name' => $lockOwner?->name,
                    'email' => $lockOwner?->email,
                    'phone' => $lockOwner?->phone,
                ];
            }),
            'items' => OrderItemResource::collection($this->whenLoaded('items')),
            'payments' => OrderPaymentResource::collection(
                $this->whenLoaded('payments')
            ),
            'status_logs' => $this->whenLoaded('statusLogs', fn () => $this->statusLogs
                ->sortBy('changed_at')
                ->map(fn ($log) => [
                    'id' => $log->id,
                    'order_id' => $log->order_id,
                    'changed_by' => $log->changed_by,
                    'changed_by_name' => $log->changedBy?->name,
                    'role' => $log->role,
                    'old_status' => $log->old_status ?? $log->from_status,
                    'new_status' => $log->new_status ?? $log->to_status,
                    'from_status' => $log->from_status,
                    'to_status' => $log->to_status,
                    'old_workflow_status' => OrderWorkflow::publicStatus($log->old_status ?? $log->from_status),
                    'new_workflow_status' => OrderWorkflow::publicStatus($log->new_status ?? $log->to_status),
                    'remarks' => $log->remarks,
                    'timestamp' => optional($log->changed_at ?? $log->created_at)->toISOString(),
                ])
                ->values()),
            'status_timeline' => $this->statusTimeline(),
            'available_actions' => $this->availableActions(),
        ];
    }

    private function statusTimeline(): array
    {
        $readyForPickupLog = $this->resource->relationLoaded('statusLogs')
            ? $this->statusLogs
                ->whereIn('to_status', [Order::STATUS_READY_FOR_HANDOFF, Order::STATUS_READY_FOR_PICKUP])
                ->sortByDesc(fn ($log) => $log->changed_at ?? $log->created_at)
                ->first()
            : null;

        return array_values(array_filter([
            [
                'status' => OrderWorkflow::STATUS_WAITING_PAYMENT,
                'label' => 'Waiting Payment',
                'timestamp' => optional($this->ordered_at ?? $this->created_at)->toISOString(),
            ],
            [
                'status' => OrderWorkflow::STATUS_PAID,
                'label' => 'Paid',
                'timestamp' => $this->payment_status === Order::PAYMENT_STATUS_PAID
                    ? optional($this->payments?->sortByDesc('paid_at')->first()?->paid_at ?? $this->updated_at)->toISOString()
                    : null,
            ],
            [
                'status' => OrderWorkflow::STATUS_IN_PREPARATION,
                'label' => 'In Preparation',
                'timestamp' => optional($this->preparation_started_at)->toISOString(),
            ],
            [
                'status' => OrderWorkflow::STATUS_READY,
                'label' => 'Ready',
                'timestamp' => optional($this->prepared_at)->toISOString(),
            ],
            [
                'status' => OrderWorkflow::STATUS_READY_FOR_PICKUP,
                'label' => 'Ready for Pickup',
                'timestamp' => $this->status === Order::STATUS_READY_FOR_HANDOFF
                    ? optional($readyForPickupLog?->changed_at ?? $readyForPickupLog?->created_at ?? $this->updated_at)->toISOString()
                    : null,
            ],
            [
                'status' => OrderWorkflow::STATUS_COMPLETED,
                'label' => 'Completed',
                'timestamp' => optional($this->completed_at)->toISOString(),
            ],
            [
                'status' => OrderWorkflow::STATUS_CANCELLED,
                'label' => 'Cancelled',
                'timestamp' => optional($this->cancelled_at)->toISOString(),
            ],
        ], fn (array $item) => $item['timestamp'] !== null));
    }

    private function availableActions(): array
    {
        return match ($this->status) {
            Order::STATUS_PENDING => ['verify_payment', 'mark_paid'],
            Order::STATUS_PAID => ['mark_preparing'],
            Order::STATUS_PREPARING => ['mark_ready'],
            Order::STATUS_READY => $this->order_type === Order::ORDER_TYPE_DELIVERY
                ? ['mark_rider_ready']
                : ['mark_ready_for_pickup'],
            Order::STATUS_READY_FOR_HANDOFF => $this->order_type === Order::ORDER_TYPE_DELIVERY
                ? ['mark_rider_ready']
                : ['mark_completed'],
            Order::STATUS_RIDER_READY => [],
            Order::STATUS_OUT_FOR_DELIVERY => ['mark_delivered'],
            default => [],
        };
    }
}
