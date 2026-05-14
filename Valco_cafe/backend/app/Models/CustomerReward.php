<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerReward extends Model
{
    protected $fillable = [
        'user_id',
        'title',
        'description',
        'points_cost',
        'status',
        'expires_at',
        'redeemed_at',
    ];

    protected function casts(): array
    {
        return [
            'expires_at' => 'datetime',
            'redeemed_at' => 'datetime',
        ];
    }
}
