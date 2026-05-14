<?php

namespace App\Support;

use App\Models\Order;

class OrderWorkflow
{
    public const STATUS_PENDING = 'pending';
    public const STATUS_WAITING_PAYMENT = 'waiting_payment';
    public const STATUS_PAID = 'paid';
    public const STATUS_IN_PREPARATION = 'in_preparation';
    public const STATUS_READY = 'ready';
    public const STATUS_READY_FOR_PICKUP = 'ready_for_pickup';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_CANCELLED = 'cancelled';

    public const ROLE_CUSTOMER = 'customer';
    public const ROLE_CASHIER = 'cashier';
    public const ROLE_BARISTA = 'barista';
    public const ROLE_DELIVERY_RIDER = 'delivery_rider';
    public const ROLE_ADMIN = 'admin';

    public const PUBLIC_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_WAITING_PAYMENT,
        self::STATUS_PAID,
        self::STATUS_IN_PREPARATION,
        self::STATUS_READY,
        self::STATUS_READY_FOR_PICKUP,
        self::STATUS_COMPLETED,
        self::STATUS_CANCELLED,
    ];

    public static function normalizeStatus(string $status): string
    {
        return match (strtolower(trim($status))) {
            self::STATUS_PENDING,
            self::STATUS_WAITING_PAYMENT,
            'pending_payment' => Order::STATUS_PENDING,
            self::STATUS_IN_PREPARATION,
            'preparing' => Order::STATUS_PREPARING,
            self::STATUS_READY_FOR_PICKUP,
            'ready_for_handoff' => Order::STATUS_READY_FOR_HANDOFF,
            default => strtolower(trim($status)),
        };
    }

    public static function publicStatus(?string $status): string
    {
        return match ($status) {
            Order::STATUS_PENDING => self::STATUS_WAITING_PAYMENT,
            Order::STATUS_PREPARING => self::STATUS_IN_PREPARATION,
            Order::STATUS_READY_FOR_HANDOFF => self::STATUS_READY_FOR_PICKUP,
            Order::STATUS_READY_FOR_RIDER,
            Order::STATUS_RIDER_READY,
            Order::STATUS_READY => self::STATUS_READY,
            Order::STATUS_PAID => self::STATUS_PAID,
            Order::STATUS_COMPLETED,
            Order::STATUS_DELIVERED => self::STATUS_COMPLETED,
            Order::STATUS_CANCELLED => self::STATUS_CANCELLED,
            default => self::STATUS_PENDING,
        };
    }

    public static function publicLabel(?string $status): string
    {
        return match (self::publicStatus($status)) {
            self::STATUS_WAITING_PAYMENT => 'Waiting Payment',
            self::STATUS_PAID => 'Paid',
            self::STATUS_IN_PREPARATION => 'In Preparation',
            self::STATUS_READY => 'Ready',
            self::STATUS_READY_FOR_PICKUP => 'Ready for Pickup',
            self::STATUS_COMPLETED => 'Completed',
            self::STATUS_CANCELLED => 'Cancelled',
            default => 'Pending',
        };
    }
}
