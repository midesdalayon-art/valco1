<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerFavorite extends Model
{
    protected $fillable = ['user_id', 'menu_item_id', 'customization_notes'];

    public function menuItem()
    {
        return $this->belongsTo(MenuItem::class);
    }
}
