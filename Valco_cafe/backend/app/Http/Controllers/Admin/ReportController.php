<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    public function index(Request $request)
    {
        $validated = $request->validate([
            'date' => ['nullable', 'date'],
        ]);

        $date = $validated['date'] ?? now()->toDateString();

        $dailySalesQuery = Payment::query()
            ->where('status', 'paid')
            ->whereDate('paid_at', $date);

        $orderSummaryQuery = Order::query()
            ->whereDate('ordered_at', $date);

        $sourceSummary = Order::query()
            ->selectRaw('source, COUNT(*) as total')
            ->whereDate('ordered_at', $date)
            ->whereNotNull('source')
            ->groupBy('source')
            ->orderBy('source')
            ->get()
            ->map(fn ($row) => [
                'source' => $row->source,
                'total' => (int) $row->total,
            ])
            ->values();

        return response()->json([
            'date' => $date,
            'daily_sales' => [
                'total_paid_sales' => (float) (clone $dailySalesQuery)->sum('amount'),
                'paid_orders_count' => (clone $dailySalesQuery)
                    ->distinct('order_id')
                    ->count('order_id'),
            ],
            'order_summary' => [
                'total_orders' => (clone $orderSummaryQuery)->count(),
                'pending' => (clone $orderSummaryQuery)->where('status', Order::STATUS_PENDING)->count(),
                'paid' => (clone $orderSummaryQuery)->where('status', Order::STATUS_PAID)->count(),
                'preparing' => (clone $orderSummaryQuery)->where('status', Order::STATUS_PREPARING)->count(),
                'ready' => (clone $orderSummaryQuery)->whereIn('status', [
                    Order::STATUS_READY_FOR_HANDOFF,
                    Order::STATUS_READY_FOR_RIDER,
                    Order::STATUS_RIDER_READY,
                    Order::STATUS_READY,
                ])->count(),
                'out_for_delivery' => (clone $orderSummaryQuery)->where('status', Order::STATUS_OUT_FOR_DELIVERY)->count(),
                'completed' => (clone $orderSummaryQuery)->where('status', Order::STATUS_COMPLETED)->count(),
                'cancelled' => (clone $orderSummaryQuery)->where('status', Order::STATUS_CANCELLED)->count(),
            ],
            'source_summary' => $sourceSummary,
        ]);
    }
}
