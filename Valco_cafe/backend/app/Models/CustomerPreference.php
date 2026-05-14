<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerPreference extends Model
{
    protected $fillable = [
        'user_id',
        'preferred_contact_method',
        'marketing_opt_in',
        'preferred_fulfillment_type',
        'preferred_payment_method',
        'payment_label',
        'language',
        'theme',
    ];

    protected function casts(): array
    {
        return ['marketing_opt_in' => 'boolean'];
    }
}
