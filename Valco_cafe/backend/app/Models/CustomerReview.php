<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerReview extends Model
{
    protected $fillable = ['user_id', 'order_id', 'rating', 'comment'];

    public function order()
    {
        return $this->belongsTo(Order::class);
    }
}
