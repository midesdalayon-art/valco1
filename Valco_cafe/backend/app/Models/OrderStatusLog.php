<?php

namespace App\Models;

use App\Support\OrderWorkflow;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class OrderStatusLog extends Model
{
    use HasFactory;

    public const UPDATED_AT = null;

    protected static function booted(): void
    {
        static::creating(function (self $log): void {
            $log->old_status ??= $log->from_status;
            $log->new_status ??= $log->to_status;
            $log->changed_at ??= $log->created_at ?? now();

            if ($log->role === null && $log->changed_by !== null) {
                $log->role = User::query()
                    ->with('role:id,slug')
                    ->find($log->changed_by)
                    ?->role
                    ?->slug;
            }

            $log->role ??= OrderWorkflow::ROLE_CUSTOMER;
        });
    }

    protected $fillable = [
        'order_id',
        'from_status',
        'to_status',
        'old_status',
        'new_status',
        'changed_by',
        'role',
        'remarks',
        'changed_at',
    ];

    protected $casts = [
        'created_at' => 'datetime',
        'changed_at' => 'datetime',
    ];

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function changedBy()
    {
        return $this->belongsTo(User::class, 'changed_by');
    }
}
