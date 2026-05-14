<?php

namespace App\Http\Controllers\Staff;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;

class QueueController extends Controller
{
    public function index()
    {
        $queue = Order::query()
            ->with([
                'items.menuItem:id,name',
                'payments',
                'user:id,name,phone,address_line,address_city',
                'handledBy:id,name,email,phone',
                'rider:id,name,role_id',
            ])
            ->whereIn('status', Order::CASHIER_WORKSPACE_STATUSES)
            ->orderBy('ordered_at')
            ->get();

        return response()->json(
            $queue->map(fn ($order) => (new OrderResource($order))->resolve())
        );
    }
}
