<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Schema;

class MenuItem extends Model
{
    use HasFactory;

    private static ?bool $hasArchivedAtColumn = null;

    protected $fillable = ['category_id', 'name', 'description', 'price', 'image_path', 'is_available', 'is_active', 'archived_at'];

    protected $appends = ['image_url'];

    protected $casts = [
        'price' => 'decimal:2',
        'is_available' => 'boolean',
        'is_active' => 'boolean',
        'archived_at' => 'datetime',
    ];

    public function category()
    {
        return $this->belongsTo(Category::class);
    }

    public function getImageUrlAttribute(): ?string
    {
        if (! $this->image_path) {
            return null;
        }

        return asset('storage/' . $this->image_path);
    }

    public function scopeNotArchived($query)
    {
        if (self::usesArchivedAtColumn()) {
            return $query->whereNull('archived_at');
        }

        return $query->where('is_active', true);
    }

    public function scopePubliclyVisible($query)
    {
        return $query
            ->when(
                self::usesArchivedAtColumn(),
                fn ($builder) => $builder->whereNull('archived_at'),
                fn ($builder) => $builder->where('is_active', true)
            )
            ->where('is_active', true)
            ->where('is_available', true);
    }

    public static function usesArchivedAtColumn(): bool
    {
        return self::$hasArchivedAtColumn ??= Schema::hasColumn('menu_items', 'archived_at');
    }
}
