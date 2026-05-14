<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'role_id',
        'name',
        'email',
        'email_verified_at',
        'phone',
        'location_type',
        'address_line',
        'address_city',
        'schedule',
        'is_online_for_delivery',
        'profile_photo_url',
        'is_active',
        'password',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'schedule' => 'array',
            'is_online_for_delivery' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function role()
    {
        return $this->belongsTo(Role::class);
    }

    public function orders()
    {
        return $this->hasMany(Order::class);
    }

    public function handledOrders()
    {
        return $this->hasMany(Order::class, 'handled_by_user_id');
    }

    public function assignedDeliveries()
    {
        return $this->hasMany(Order::class, 'rider_id');
    }

    public function deliveries()
    {
        return $this->hasMany(Delivery::class, 'rider_id');
    }

    public function hasRole(string ...$roles): bool
    {
        $slug = $this->role?->slug;

        return $slug !== null && in_array($slug, $roles, true);
    }

    public function isAdmin(): bool
    {
        return $this->hasRole('admin');
    }
}
