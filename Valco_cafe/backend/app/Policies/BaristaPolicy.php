<?php

namespace App\Policies;

use App\Models\Order;
use App\Models\OrderItem;
use App\Models\User;

class BaristaPolicy
{
    public function viewAny(User $user): bool
    {
        return $user->hasRole('barista');
    }

    public function view(User $user, Order $order): bool
    {
        return $user->hasRole('barista');
    }

    public function update(User $user, Order|OrderItem $resource): bool
    {
        return $user->hasRole('barista');
    }
}
