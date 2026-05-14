<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class OrderItem extends Model
{
    use HasFactory;

    public const PREPARATION_STATUS_PENDING = 'pending';
    public const PREPARATION_STATUS_PREPARING = 'preparing';
    public const PREPARATION_STATUS_READY = 'ready';
    public const PREPARATION_STATUS_CANCELLED = 'cancelled';

    public const PREPARATION_STATUSES = [
        self::PREPARATION_STATUS_PENDING,
        self::PREPARATION_STATUS_PREPARING,
        self::PREPARATION_STATUS_READY,
        self::PREPARATION_STATUS_CANCELLED,
    ];

    protected $fillable = [
        'order_id',
        'menu_item_id',
        'item_name',
        'quantity',
        'unit_price',
        'line_total',
        'notes',
        'preparation_status',
        'preparation_started_at',
        'preparation_completed_at',
        'preparation_notes',
        'is_priority',
    ];

    protected $casts = [
        'unit_price' => 'decimal:2',
        'line_total' => 'decimal:2',
        'preparation_started_at' => 'datetime',
        'preparation_completed_at' => 'datetime',
        'is_priority' => 'boolean',
    ];

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function menuItem()
    {
        return $this->belongsTo(MenuItem::class);
    }
}
