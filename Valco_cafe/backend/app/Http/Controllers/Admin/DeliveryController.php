<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\User;

class DeliveryController extends Controller
{
    public function index()
    {
        $available = Order::query()
            ->with(['user:id,name', 'latestDeliveryTracking'])
            ->where('status', Order::STATUS_RIDER_READY)
            ->whereNull('rider_id')
            ->latest()
            ->limit(20)
            ->get();

        $active = Order::query()
            ->with(['user:id,name', 'rider:id,name,is_online_for_delivery', 'latestDeliveryTracking'])
            ->whereNotNull('rider_id')
            ->whereIn('delivery_status', [Order::DELIVERY_STATUS_ACCEPTED, Order::DELIVERY_STATUS_PICKED_UP])
            ->latest('rider_accepted_at')
            ->limit(20)
            ->get();

        $completed = Order::query()
            ->with(['user:id,name', 'rider:id,name', 'latestDeliveryTracking'])
            ->where('delivery_status', Order::DELIVERY_STATUS_DELIVERED)
            ->latest('delivered_at')
            ->limit(20)
            ->get();

        $riders = User::query()
            ->with('role:id,slug,name')
            ->whereHas('role', fn ($query) => $query->where('slug', 'delivery_rider'))
            ->orderByDesc('is_online_for_delivery')
            ->orderBy('name')
            ->get([
                'id',
                'role_id',
                'name',
                'email',
                'phone',
                'is_active',
                'is_online_for_delivery',
                'schedule',
            ]);

        return response()->json([
            'summary' => [
                'available_orders' => $available->count(),
                'active_deliveries' => $active->count(),
                'completed_today' => Order::query()
                    ->where('delivery_status', Order::DELIVERY_STATUS_DELIVERED)
                    ->whereDate('delivered_at', now()->toDateString())
                    ->count(),
                'riders_online' => $riders->where('is_online_for_delivery', true)->count(),
            ],
            'riders' => $riders,
            'available_orders' => $available,
            'active_deliveries' => $active,
            'recent_completed' => $completed,
        ]);
    }
}
