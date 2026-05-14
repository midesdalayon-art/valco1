<?php

namespace App\Http\Controllers\Rider;

use App\Http\Controllers\Controller;
use App\Http\Requests\Rider\UpdateAvailabilityRequest;
use App\Models\Order;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    private function baseQuery()
    {
        return Order::query()
            ->with([
                'items.menuItem:id,name',
                'payments',
                'user:id,name,phone,address_line,address_city',
                'rider:id,name,role_id,is_online_for_delivery',
            ])
            ->where('source', Order::SOURCE_MOBILE_APP)
            ->where('order_type', Order::ORDER_TYPE_DELIVERY);
    }

    public function available(Request $request)
    {
        $user = $request->user();

        if (! $user?->is_online_for_delivery) {
            return response()->json([
                'online' => false,
                'orders' => [],
            ]);
        }

        $orders = $this->baseQuery()
            ->where('status', Order::STATUS_RIDER_READY)
            ->where('payment_status', Order::PAYMENT_STATUS_PAID)
            ->whereNull('rider_id')
            ->orderBy('created_at')
            ->get();

        return response()->json([
            'online' => (bool) $user?->is_online_for_delivery,
            'orders' => $orders,
        ]);
    }

    public function mine(Request $request)
    {
        $user = $request->user();

        $orders = $this->baseQuery()
            ->where('rider_id', $user?->id)
            ->where(function ($query) {
                $query->whereNotIn('status', [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED])
                    ->orWhereNull('status');
            })
            ->orderByDesc('rider_accepted_at')
            ->orderBy('created_at')
            ->get();

        return response()->json([
            'online' => (bool) $user?->is_online_for_delivery,
            'orders' => $orders,
        ]);
    }

    public function history(Request $request)
    {
        $user = $request->user();

        $orders = $this->baseQuery()
            ->where('rider_id', $user?->id)
            ->whereIn('status', [Order::STATUS_COMPLETED, Order::STATUS_DELIVERED])
            ->orderByDesc('delivered_at')
            ->orderByDesc('completed_at')
            ->limit(50)
            ->get();

        return response()->json([
            'online' => (bool) $user?->is_online_for_delivery,
            'orders' => $orders,
        ]);
    }

    public function updateAvailability(UpdateAvailabilityRequest $request)
    {
        $user = $request->user();
        $user->update([
            'is_online_for_delivery' => $request->validated('online'),
        ]);

        return response()->json([
            'message' => 'Rider availability updated.',
            'online' => (bool) $user->is_online_for_delivery,
            'user' => $user->fresh()->load('role'),
        ]);
    }
}
