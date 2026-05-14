<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Order extends Model
{
    use HasFactory;

    public const STATUS_PENDING = 'pending_payment';
    public const STATUS_WAITING_PAYMENT = self::STATUS_PENDING;
    public const STATUS_PAID = 'paid';
    public const STATUS_PREPARING = 'preparing';
    public const STATUS_IN_PREPARATION = self::STATUS_PREPARING;
    public const STATUS_READY_FOR_HANDOFF = 'ready_for_handoff';
    public const STATUS_READY_FOR_PICKUP = self::STATUS_READY_FOR_HANDOFF;
    public const STATUS_READY_FOR_RIDER = 'ready_for_rider';
    public const STATUS_RIDER_READY = 'rider_ready';
    public const STATUS_READY = 'ready';
    public const STATUS_OUT_FOR_DELIVERY = 'out_for_delivery';
    public const STATUS_DELIVERED = 'delivered';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_CANCELLED = 'cancelled';

    public const PAYMENT_STATUS_PENDING = 'pending';
    public const PAYMENT_STATUS_PAID = 'paid';
    public const PAYMENT_STATUS_FAILED = 'failed';

    public const SOURCE_MOBILE_APP = 'mobile_app';
    public const SOURCE_KIOSK = 'kiosk';
    public const SOURCE_CASHIER = 'cashier';

    public const ORDER_TYPE_DINE_IN = 'dine_in';
    public const ORDER_TYPE_PICKUP = 'pickup';
    public const ORDER_TYPE_DELIVERY = 'delivery';

    public const PREPARATION_STATUS_PENDING = 'pending';
    public const PREPARATION_STATUS_PREPARING = 'preparing';
    public const PREPARATION_STATUS_READY = 'ready';

    public const DELIVERY_STATUS_ASSIGNED = 'assigned';
    public const DELIVERY_STATUS_ACCEPTED = 'accepted';
    public const DELIVERY_STATUS_PICKED_UP = 'picked_up';
    public const DELIVERY_STATUS_ON_THE_WAY = 'on_the_way';
    public const DELIVERY_STATUS_DELIVERED = 'delivered';
    public const DELIVERY_STATUS_CANCELLED = 'cancelled';

    public const ACTIVE_QUEUE_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_PAID,
        self::STATUS_PREPARING,
        self::STATUS_READY_FOR_HANDOFF,
        self::STATUS_READY_FOR_RIDER,
        self::STATUS_RIDER_READY,
        self::STATUS_READY,
        self::STATUS_OUT_FOR_DELIVERY,
    ];

    public const CASHIER_WORKSPACE_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_PAID,
        self::STATUS_PREPARING,
        self::STATUS_READY_FOR_HANDOFF,
        self::STATUS_READY_FOR_RIDER,
        self::STATUS_RIDER_READY,
        self::STATUS_READY,
        self::STATUS_OUT_FOR_DELIVERY,
        self::STATUS_COMPLETED,
    ];

    public const ALL_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_PAID,
        self::STATUS_PREPARING,
        self::STATUS_READY_FOR_HANDOFF,
        self::STATUS_READY_FOR_RIDER,
        self::STATUS_RIDER_READY,
        self::STATUS_READY,
        self::STATUS_OUT_FOR_DELIVERY,
        self::STATUS_DELIVERED,
        self::STATUS_COMPLETED,
        self::STATUS_CANCELLED,
    ];

    public const FINAL_SUCCESS_STATUSES = [
        self::STATUS_COMPLETED,
        self::STATUS_DELIVERED,
    ];

    public const ADMIN_FINALIZED_STATUSES = [
        self::STATUS_PAID,
        self::STATUS_COMPLETED,
    ];

    public const CASHIER_LOCKABLE_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_READY_FOR_HANDOFF,
        self::STATUS_READY_FOR_RIDER,
        self::STATUS_RIDER_READY,
        self::STATUS_READY,
    ];

    public const CASHIER_LOCK_TIMEOUT_MINUTES = 5;

    public const PAYMENT_STATUSES = [
        self::PAYMENT_STATUS_PENDING,
        self::PAYMENT_STATUS_PAID,
        self::PAYMENT_STATUS_FAILED,
    ];

    public const SOURCES = [
        self::SOURCE_MOBILE_APP,
        self::SOURCE_KIOSK,
        self::SOURCE_CASHIER,
    ];

    public const ORDER_TYPES = [
        self::ORDER_TYPE_DINE_IN,
        self::ORDER_TYPE_PICKUP,
        self::ORDER_TYPE_DELIVERY,
    ];

    public const PREPARATION_STATUSES = [
        self::PREPARATION_STATUS_PENDING,
        self::PREPARATION_STATUS_PREPARING,
        self::PREPARATION_STATUS_READY,
    ];

    protected static function booted(): void
    {
        static::saved(function (self $order): void {
            if (
                ! $order->wasChanged('status')
                && ! $order->wasChanged('payment_status')
            ) {
                return;
            }

            if (
                $order->status !== self::STATUS_PAID
                && $order->payment_status !== self::PAYMENT_STATUS_PAID
            ) {
                return;
            }

            if ($order->user_id === null) {
                return;
            }

            LoyaltyTransaction::query()->firstOrCreate(
                [
                    'order_id' => $order->id,
                    'type' => 'order_payment_reward',
                ],
                [
                    'user_id' => $order->user_id,
                    'points' => 1,
                    'description' => sprintf(
                        'Earned 1 loyalty point for paid order %s.',
                        $order->order_number
                    ),
                ],
            );
        });
    }

    protected $fillable = [
        'order_number',
        'queue_number',
        'user_id',
        'rider_id',
        'handled_by_user_id',
        'cashier_id',
        'barista_id',
        'delivery_rider_id',
        'locked_by',
        'source',
        'order_type',
        'customer_name',
        'customer_phone',
        'customer_notes',
        'guest_name',
        'guest_phone',
        'pickup_name',
        'delivery_address',
        'notes',
        'delivery_status',
        'assigned_at',
        'rider_accepted_at',
        'picked_up_at',
        'on_the_way_at',
        'delivered_at',
        'estimated_delivery_time',
        'delivery_notes',
        'special_delivery_notes',
        'proof_of_delivery_note',
        'proof_of_delivery_photo_url',
        'proof_of_delivery_recipient',
        'delivery_proof_note',
        'delivery_proof_photo_url',
        'delivered_receiver_name',
        'customer_confirmed_delivery_at',
        'customer_reported_delivery_issue_at',
        'delivery_issue_note',
        'preparation_started_at',
        'prepared_at',
        'status',
        'payment_status',
        'subtotal',
        'delivery_fee',
        'total',
        'ordered_at',
        'locked_at',
        'completed_at',
        'cancelled_at',
    ];

    protected $casts = [
        'queue_number' => 'integer',
        'subtotal' => 'decimal:2',
        'delivery_fee' => 'decimal:2',
        'total' => 'decimal:2',
        'ordered_at' => 'datetime',
        'locked_at' => 'datetime',
        'assigned_at' => 'datetime',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'rider_accepted_at' => 'datetime',
        'picked_up_at' => 'datetime',
        'on_the_way_at' => 'datetime',
        'delivered_at' => 'datetime',
        'estimated_delivery_time' => 'datetime',
        'completed_at' => 'datetime',
        'cancelled_at' => 'datetime',
        'customer_confirmed_delivery_at' => 'datetime',
        'customer_reported_delivery_issue_at' => 'datetime',
        'preparation_started_at' => 'datetime',
        'prepared_at' => 'datetime',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function items()
    {
        return $this->hasMany(OrderItem::class);
    }

    public function rider()
    {
        return $this->belongsTo(User::class, 'rider_id');
    }

    public function deliveryRider()
    {
        return $this->belongsTo(User::class, 'delivery_rider_id');
    }

    public function handledBy()
    {
        return $this->belongsTo(User::class, 'handled_by_user_id');
    }

    public function cashier()
    {
        return $this->belongsTo(User::class, 'cashier_id');
    }

    public function barista()
    {
        return $this->belongsTo(User::class, 'barista_id');
    }

    public function lockedBy()
    {
        return $this->belongsTo(User::class, 'locked_by');
    }

    public function payments()
    {
        return $this->hasMany(Payment::class);
    }

    public function statusLogs()
    {
        return $this->hasMany(OrderStatusLog::class);
    }

    public function latestDeliveryTracking()
    {
        return $this->hasOne(DeliveryTracking::class)->latestOfMany();
    }

    public function deliveryTrackings()
    {
        return $this->hasMany(DeliveryTracking::class);
    }

    public function delivery()
    {
        return $this->hasOne(Delivery::class);
    }

    public function review()
    {
        return $this->hasOne(CustomerReview::class);
    }

    public function hasActiveCashierLock(): bool
    {
        return $this->locked_by !== null
            && $this->locked_at !== null
            && $this->locked_at->gt(now()->subMinutes(self::CASHIER_LOCK_TIMEOUT_MINUTES));
    }

    public function isLockedByUser(?int $userId): bool
    {
        return $userId !== null
            && $this->hasActiveCashierLock()
            && (int) $this->locked_by === (int) $userId;
    }

    public function cashierLockExpiresAt()
    {
        return $this->locked_at?->copy()->addMinutes(self::CASHIER_LOCK_TIMEOUT_MINUTES);
    }

    public function isAdminFinalized(): bool
    {
        return in_array($this->status, self::ADMIN_FINALIZED_STATUSES, true);
    }

    public function isDeliveryOrder(): bool
    {
        return $this->order_type === self::ORDER_TYPE_DELIVERY;
    }

    public function isReadyForRider(): bool
    {
        return in_array($this->status, [self::STATUS_READY_FOR_RIDER, self::STATUS_RIDER_READY], true);
    }

    public function isReadyForHandoff(): bool
    {
        return in_array($this->status, [self::STATUS_READY_FOR_HANDOFF, self::STATUS_READY], true);
    }

    public function isReadyForPreparation(): bool
    {
        return in_array($this->status, [self::STATUS_PAID, self::STATUS_PREPARING], true);
    }

    public function preparationStatus(): string
    {
        return match ($this->status) {
            self::STATUS_PREPARING => self::PREPARATION_STATUS_PREPARING,
            self::STATUS_READY_FOR_HANDOFF,
            self::STATUS_READY_FOR_RIDER,
            self::STATUS_RIDER_READY,
            self::STATUS_READY,
            self::STATUS_OUT_FOR_DELIVERY,
            self::STATUS_DELIVERED,
            self::STATUS_COMPLETED => self::PREPARATION_STATUS_READY,
            default => self::PREPARATION_STATUS_PENDING,
        };
    }
}
