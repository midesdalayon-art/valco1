<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class GalleryItem extends Model {
    protected $fillable = [
        'title', 'caption', 'image_path', 'sort_order', 'is_visible'
    ];

    protected $casts = [
        'is_visible' => 'boolean',
        'sort_order' => 'integer',
    ];

    protected $appends = ['image_url'];

    public function getImageUrlAttribute(): ?string {
        if (!$this->image_path) return null;
        return asset('storage/' . $this->image_path);
    }
}
