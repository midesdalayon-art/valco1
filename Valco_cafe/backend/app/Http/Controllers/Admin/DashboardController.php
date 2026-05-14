<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\StaffLog;
use Carbon\Carbon;
use Carbon\CarbonPeriod;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    private const ANALYTICS_MINIMUM_COMPLETED_ORDERS = 5;

    public function index(Request $request)
    {
        $validated = $request->validate([
            'date' => ['nullable', 'date'],
            'period' => ['nullable', 'in:day,week,month'],
        ]);

        $anchor = isset($validated['date'])
            ? Carbon::parse($validated['date'])
            : now();
        $period = $validated['period'] ?? 'day';
        $generatedAt = now();

        [$start, $end, $previousStart, $previousEnd] = $this->resolveWindow($anchor, $period);
        $todayStart = $anchor->copy()->startOfDay();
        $todayEnd = $anchor->copy()->endOfDay();

        $ordersInRange = Order::query()->whereBetween('ordered_at', [$start, $end]);
        $paymentsInRange = Payment::query()
            ->where('status', Payment::STATUS_PAID)
            ->whereBetween('paid_at', [$start, $end]);
        $previousPaymentsInRange = Payment::query()
            ->where('status', Payment::STATUS_PAID)
            ->whereBetween('paid_at', [$previousStart, $previousEnd]);

        $recentOrders = Order::query()
            ->with([
                'user:id,name,email,phone',
                'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            ])
            ->where('ordered_at', '>=', $anchor->copy()->subDays(30)->startOfDay())
            ->where('ordered_at', '<=', $anchor->copy()->endOfDay())
            ->orderByDesc('ordered_at')
            ->orderByDesc('id')
            ->limit(24)
            ->get()
            ->map(fn (Order $order) => (new OrderResource($order))->resolve())
            ->values();

        $totalSales = (float) $paymentsInRange->sum('amount');
        $previousTotalSales = (float) $previousPaymentsInRange->sum('amount');
        $paidOrdersCount = (int) (clone $paymentsInRange)
            ->distinct()
            ->count('order_id');

        $orderTypeBreakdown = (clone $ordersInRange)
            ->select('order_type', DB::raw('COUNT(*) as total'))
            ->groupBy('order_type')
            ->pluck('total', 'order_type');

        $paymentMethodRaw = (clone $paymentsInRange)
            ->selectRaw('method, COALESCE(SUM(amount), 0) as total')
            ->groupBy('method')
            ->orderByDesc('total')
            ->get();
        $paymentMethodTotal = (float) $paymentMethodRaw->sum('total');

        $paymentMethodSummary = $paymentMethodRaw
            ->map(fn ($row) => [
                'method' => (string) $row->method,
                'total' => (float) $row->total,
                'share_percentage' => $paymentMethodTotal > 0
                    ? round((((float) $row->total) / $paymentMethodTotal) * 100, 1)
                    : 0,
            ])
            ->values();
        $paymentBreakdownNote = $paymentMethodSummary->count() === 1
            ? 'All transactions via ' . $this->formatPaymentMethod((string) $paymentMethodSummary->first()['method'])
            : null;

        $statusSummary = (clone $ordersInRange)
            ->select('status', DB::raw('COUNT(*) as total'))
            ->groupBy('status')
            ->orderBy('status')
            ->get()
            ->map(fn ($row) => [
                'status' => (string) $row->status,
                'total' => (int) $row->total,
            ])
            ->values();
        $statusBreakdownVisible = $statusSummary
            ->filter(fn (array $item) => ($item['total'] ?? 0) > 0)
            ->count() > 1;

        $sourceSummary = (clone $ordersInRange)
            ->select('source', DB::raw('COUNT(*) as total'))
            ->groupBy('source')
            ->orderBy('source')
            ->get()
            ->map(fn ($row) => [
                'source' => (string) $row->source,
                'total' => (int) $row->total,
            ])
            ->values();

        $topSellingItemsBase = OrderItem::query()
            ->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->selectRaw('order_items.item_name, SUM(order_items.quantity) as quantity_sold, SUM(order_items.line_total) as total_sales')
            ->whereBetween('orders.ordered_at', [$start, $end])
            ->where('orders.status', '!=', Order::STATUS_CANCELLED)
            ->groupBy('order_items.item_name');

        $topSellingItems = (clone $topSellingItemsBase)
            ->orderByDesc('quantity_sold')
            ->orderByDesc('total_sales')
            ->limit(5)
            ->get()
            ->map(fn ($row) => [
                'item_name' => (string) $row->item_name,
                'quantity_sold' => (int) $row->quantity_sold,
                'total_sales' => (float) $row->total_sales,
            ])
            ->values();
        $topItemNames = $topSellingItems
            ->pluck('item_name')
            ->filter()
            ->values();

        $lowPerformingItems = (clone $topSellingItemsBase)
            ->when(
                $topItemNames->isNotEmpty(),
                fn ($query) => $query->whereNotIn('order_items.item_name', $topItemNames->all()),
            )
            ->orderBy('quantity_sold')
            ->orderBy('total_sales')
            ->limit(3)
            ->get()
            ->map(fn ($row) => [
                'item_name' => (string) $row->item_name,
                'quantity_sold' => (int) $row->quantity_sold,
                'total_sales' => (float) $row->total_sales,
            ])
            ->values();

        $salesTrend = $this->buildSalesTrend($start, $end, $previousStart, $previousEnd, $period);
        $activeOrdersCount = Order::query()
            ->whereIn('status', Order::ACTIVE_QUEUE_STATUSES)
            ->count();
        $pendingOrdersCount = Order::query()
            ->whereIn('status', [
                Order::STATUS_PENDING,
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
                Order::STATUS_READY,
            ])
            ->count();
        $hasRecentSales = $anchor->isToday()
            ? Payment::query()
                ->where('status', Payment::STATUS_PAID)
                ->where('paid_at', '>=', $generatedAt->copy()->subMinutes(30))
                ->exists()
            : true;
        $alerts = $this->buildAlerts($anchor, $pendingOrdersCount, $hasRecentSales, $generatedAt);

        $completedOrdersForAnalytics = Order::query()
            ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
            ->whereNotNull('completed_at')
            ->whereBetween('completed_at', [$todayStart, $todayEnd])
            ->whereRaw('completed_at >= ordered_at')
            ->count();
        $analyticsReady = $completedOrdersForAnalytics >= self::ANALYTICS_MINIMUM_COMPLETED_ORDERS;

        $averagePreparationMinutes = $this->averagePreparationMinutes($todayStart, $todayEnd);
        $averageWaitMinutes = $this->averageWaitMinutes($todayStart, $todayEnd);
        $systemHealth = $this->buildSystemHealth(
            pendingOrdersCount: $pendingOrdersCount,
            averageWaitMinutes: $averageWaitMinutes,
            hasRecentSales: $hasRecentSales,
            analyticsReady: $analyticsReady,
        );

        return response()->json([
            'selected_date' => $anchor->toDateString(),
            'period' => $period,
            'meta' => [
                'last_updated_at' => $generatedAt->toIso8601String(),
                'auto_refresh_seconds' => 60,
            ],
            'analytics' => [
                'ready' => $analyticsReady,
                'minimum_completed_orders' => self::ANALYTICS_MINIMUM_COMPLETED_ORDERS,
                'completed_orders_sample_size' => $completedOrdersForAnalytics,
                'message' => $analyticsReady
                    ? 'Validated using today\'s completed orders.'
                    : 'Not enough data yet',
            ],
            'summary' => [
                'total_orders_today' => (clone $ordersInRange)->count(),
                'total_sales_today' => $totalSales,
                'average_order_value_today' => $paidOrdersCount > 0
                    ? round($totalSales / $paidOrdersCount, 2)
                    : 0,
                'active_orders_count' => $activeOrdersCount,
                'pending_orders_count' => $pendingOrdersCount,
                'preparing_orders_count' => Order::query()
                    ->where('status', Order::STATUS_PREPARING)
                    ->count(),
                'completed_orders_count' => Order::query()
                    ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
                    ->whereBetween('completed_at', [$start, $end])
                    ->count(),
                'kiosk_orders_count' => (clone $ordersInRange)
                    ->where('source', Order::SOURCE_KIOSK)
                    ->count(),
                'sales_comparison_percentage' => $this->comparisonPercentage($totalSales, $previousTotalSales),
                'previous_period_sales_total' => $previousTotalSales,
                'dine_in_orders_count' => (int) ($orderTypeBreakdown[Order::ORDER_TYPE_DINE_IN] ?? 0),
                'takeout_orders_count' => (int) ($orderTypeBreakdown[Order::ORDER_TYPE_PICKUP] ?? 0),
                'delivery_orders_count' => (int) ($orderTypeBreakdown[Order::ORDER_TYPE_DELIVERY] ?? 0),
                'alert_count' => $alerts->count(),
            ],
            'sales_trend' => $salesTrend,
            'status_summary' => $statusSummary,
            'status_breakdown_visible' => $statusBreakdownVisible,
            'source_summary' => $sourceSummary,
            'payment_method_summary' => $paymentMethodSummary,
            'payment_breakdown_note' => $paymentBreakdownNote,
            'top_selling_items' => $topSellingItems,
            'low_performing_items' => $lowPerformingItems,
            'recent_orders' => $recentOrders,
            'alerts' => $alerts->values(),
            'activity_feed' => $this->activityFeed(),
            'revenue_goal' => $this->buildRevenueGoal($anchor, $totalSales),
            'system_health' => $systemHealth,
            'insights' => [
                'peak_hour_label' => $this->peakHourLabel($todayStart, $todayEnd),
                'most_used_payment_method' => (string) optional($paymentMethodRaw->first())->method,
                'top_customer_name' => $this->topCustomerName($todayStart, $todayEnd),
                'slowest_order_minutes' => $this->slowestOrderMinutes($todayStart, $todayEnd),
            ],
            'performance' => [
                'average_preparation_minutes' => $averagePreparationMinutes,
                'average_wait_minutes' => $averageWaitMinutes,
                'order_completion_rate' => $this->completionRate($start, $end),
            ],
        ]);
    }

    private function resolveWindow(Carbon $anchor, string $period): array
    {
        return match ($period) {
            'week' => [
                $anchor->copy()->startOfWeek(),
                $anchor->copy()->endOfWeek(),
                $anchor->copy()->subWeek()->startOfWeek(),
                $anchor->copy()->subWeek()->endOfWeek(),
            ],
            'month' => [
                $anchor->copy()->startOfMonth(),
                $anchor->copy()->endOfMonth(),
                $anchor->copy()->subMonthNoOverflow()->startOfMonth(),
                $anchor->copy()->subMonthNoOverflow()->endOfMonth(),
            ],
            default => [
                $anchor->copy()->startOfDay(),
                $anchor->copy()->endOfDay(),
                $anchor->copy()->subDay()->startOfDay(),
                $anchor->copy()->subDay()->endOfDay(),
            ],
        };
    }

    private function buildSalesTrend(
        Carbon $start,
        Carbon $end,
        Carbon $previousStart,
        Carbon $previousEnd,
        string $period
    ): Collection {
        if ($period === 'day') {
            $currentRaw = Payment::query()
                ->selectRaw('FLOOR(EXTRACT(HOUR FROM paid_at) / 3) as slot, COALESCE(SUM(amount), 0) as total')
                ->where('status', Payment::STATUS_PAID)
                ->whereBetween('paid_at', [$start, $end])
                ->groupBy('slot')
                ->pluck('total', 'slot');
            $previousRaw = Payment::query()
                ->selectRaw('FLOOR(EXTRACT(HOUR FROM paid_at) / 3) as slot, COALESCE(SUM(amount), 0) as total')
                ->where('status', Payment::STATUS_PAID)
                ->whereBetween('paid_at', [$previousStart, $previousEnd])
                ->groupBy('slot')
                ->pluck('total', 'slot');

            return collect(range(0, 7))->map(function (int $slot) use ($start, $currentRaw, $previousRaw) {
                $hour = $slot * 3;

                return [
                    'date' => $start->copy()->setHour($hour)->toISOString(),
                    'label' => $start->copy()->setHour($hour)->format('g A'),
                    'total_sales' => (float) ($currentRaw[$slot] ?? 0),
                    'comparison_total_sales' => (float) ($previousRaw[$slot] ?? 0),
                ];
            })->values();
        }

        $currentRaw = Payment::query()
            ->selectRaw('DATE(paid_at) as paid_date, COALESCE(SUM(amount), 0) as total')
            ->where('status', Payment::STATUS_PAID)
            ->whereBetween('paid_at', [$start, $end])
            ->groupBy('paid_date')
            ->orderBy('paid_date')
            ->get()
            ->keyBy('paid_date');

        $previousRaw = Payment::query()
            ->selectRaw('DATE(paid_at) as paid_date, COALESCE(SUM(amount), 0) as total')
            ->where('status', Payment::STATUS_PAID)
            ->whereBetween('paid_at', [$previousStart, $previousEnd])
            ->groupBy('paid_date')
            ->orderBy('paid_date')
            ->get()
            ->values();

        return collect(CarbonPeriod::create($start, $end))
            ->values()
            ->map(function (Carbon $date, int $index) use ($currentRaw, $previousRaw, $period) {
                $key = $date->toDateString();
                $currentEntry = $currentRaw->get($key);
                $comparisonEntry = $previousRaw->get($index);

                return [
                    'date' => $key,
                    'label' => $period === 'week'
                        ? $date->format('D')
                        : $date->format('M j'),
                    'total_sales' => (float) ($currentEntry->total ?? 0),
                    'comparison_total_sales' => (float) ($comparisonEntry->total ?? 0),
                ];
            })
            ->values();
    }

    private function buildAlerts(
        Carbon $anchor,
        int $pendingOrdersCount,
        bool $hasRecentSales,
        Carbon $now
    ): Collection {
        $alerts = collect();

        if ($pendingOrdersCount > 4) {
            $alerts->push([
                'level' => 'warning',
                'message' => 'High pending orders',
            ]);
        }

        if ($anchor->isToday() && ! $hasRecentSales) {
            $alerts->push([
                'level' => 'warning',
                'message' => 'No sales in last 30 minutes',
            ]);
        }

        $baristaDelay = Order::query()
            ->whereIn('status', [Order::STATUS_PAID, Order::STATUS_PREPARING])
            ->where('ordered_at', '<=', $now->copy()->subMinutes(8))
            ->exists();

        if ($baristaDelay) {
            $alerts->push([
                'level' => 'warning',
                'message' => 'Barista delay detected',
            ]);
        }

        if ($alerts->isEmpty()) {
            $alerts->push([
                'level' => 'ok',
                'message' => 'System operating normally',
            ]);
        }

        return $alerts;
    }

    private function peakHourLabel(Carbon $start, Carbon $end): string
    {
        $peak = Order::query()
            ->selectRaw('EXTRACT(HOUR FROM ordered_at) as hour_slot, COUNT(*) as total')
            ->whereBetween('ordered_at', [$start, $end])
            ->groupBy('hour_slot')
            ->orderByDesc('total')
            ->orderBy('hour_slot')
            ->first();

        if (! $peak) {
            return '';
        }

        $hour = (int) $peak->hour_slot;
        $from = $start->copy()->setHour($hour)->minute(0);
        $to = $from->copy()->addHour();

        return $from->format('gA') . '-' . $to->format('gA');
    }

    private function topCustomerName(Carbon $start, Carbon $end): string
    {
        $customer = Order::query()
            ->selectRaw("
                COALESCE(
                    NULLIF(customer_name, ''),
                    NULLIF(guest_name, ''),
                    NULLIF(pickup_name, ''),
                    'Walk-in Customer'
                ) as customer_label,
                COUNT(*) as total
            ")
            ->whereBetween('ordered_at', [$start, $end])
            ->groupBy('customer_label')
            ->orderByDesc('total')
            ->first();

        return (string) ($customer->customer_label ?? '');
    }

    private function slowestOrderMinutes(Carbon $start, Carbon $end): float
    {
        $seconds = Order::query()
            ->selectRaw('MAX(EXTRACT(EPOCH FROM (completed_at - ordered_at))) as max_seconds')
            ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
            ->whereNotNull('completed_at')
            ->whereBetween('completed_at', [$start, $end])
            ->whereRaw('completed_at >= ordered_at')
            ->value('max_seconds');

        return $seconds !== null ? round(((float) $seconds) / 60, 1) : 0;
    }

    private function averagePreparationMinutes(Carbon $start, Carbon $end): float
    {
        $seconds = Order::query()
            ->selectRaw('AVG(EXTRACT(EPOCH FROM (prepared_at - preparation_started_at))) as avg_seconds')
            ->whereNotNull('preparation_started_at')
            ->whereNotNull('prepared_at')
            ->whereBetween('prepared_at', [$start, $end])
            ->whereRaw('prepared_at >= preparation_started_at')
            ->value('avg_seconds');

        return $seconds !== null ? round(((float) $seconds) / 60, 1) : 0;
    }

    private function averageWaitMinutes(Carbon $start, Carbon $end): float
    {
        $seconds = Order::query()
            ->selectRaw('AVG(EXTRACT(EPOCH FROM (completed_at - ordered_at))) as avg_seconds')
            ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
            ->whereNotNull('completed_at')
            ->whereBetween('completed_at', [$start, $end])
            ->whereRaw('completed_at >= ordered_at')
            ->value('avg_seconds');

        return $seconds !== null ? round(((float) $seconds) / 60, 1) : 0;
    }

    private function completionRate(Carbon $start, Carbon $end): float
    {
        $totalOrders = Order::query()->whereBetween('ordered_at', [$start, $end])->count();
        if ($totalOrders === 0) {
            return 0;
        }

        $completedOrders = Order::query()
            ->whereIn('status', Order::FINAL_SUCCESS_STATUSES)
            ->whereBetween('ordered_at', [$start, $end])
            ->count();

        return round(($completedOrders / $totalOrders) * 100, 1);
    }

    private function comparisonPercentage(float $current, float $previous): float
    {
        if ($previous <= 0) {
            return $current > 0 ? 100 : 0;
        }

        return round((($current - $previous) / $previous) * 100, 1);
    }

    private function activityFeed(): Collection
    {
        return StaffLog::query()
            ->with([
                'user:id,name',
                'order:id,order_number',
            ])
            ->latest('created_at')
            ->latest('id')
            ->limit(8)
            ->get()
            ->map(function (StaffLog $log) {
                return [
                    'id' => $log->id,
                    'actor_name' => (string) ($log->user?->name ?? 'System'),
                    'action' => (string) $log->action,
                    'message' => $this->activityMessageFor($log),
                    'order_number' => (string) ($log->order?->order_number ?? ''),
                    'created_at' => optional($log->created_at)->toIso8601String(),
                ];
            })
            ->values();
    }

    private function activityMessageFor(StaffLog $log): string
    {
        $orderNumber = $log->order?->order_number;

        return match ($log->action) {
            'cashier_pos_order_created' => $orderNumber
                ? "Order {$orderNumber} created at POS"
                : 'POS order created',
            'order_payment_verified' => $orderNumber
                ? "Payment confirmed for {$orderNumber}"
                : 'Order payment confirmed',
            'order_status_updated' => $orderNumber
                ? "Order {$orderNumber} moved to " . $this->formatStatus((string) data_get($log->meta, 'to'))
                : 'Order status updated',
            'barista_preparation_updated' => $orderNumber
                ? "Barista updated {$orderNumber}"
                : 'Barista updated order preparation',
            'order_delivery_updated' => $orderNumber
                ? "Delivery updated for {$orderNumber}"
                : 'Delivery status updated',
            default => $orderNumber
                ? ucfirst(str_replace('_', ' ', $log->action)) . " for {$orderNumber}"
                : ucfirst(str_replace('_', ' ', $log->action)),
        };
    }

    private function buildRevenueGoal(Carbon $anchor, float $actualTotal): array
    {
        $history = Payment::query()
            ->selectRaw('DATE(paid_at) as paid_date, COALESCE(SUM(amount), 0) as total')
            ->where('status', Payment::STATUS_PAID)
            ->whereBetween('paid_at', [
                $anchor->copy()->subDays(7)->startOfDay(),
                $anchor->copy()->subDay()->endOfDay(),
            ])
            ->groupBy('paid_date')
            ->orderBy('paid_date')
            ->get();

        if ($history->count() < 3) {
            return [
                'ready' => false,
                'target' => 0,
                'actual' => $actualTotal,
                'progress_percentage' => 0,
                'basis_label' => 'Waiting for more paid-sales history',
            ];
        }

        $target = round((float) $history->avg('total'), 2);
        $progress = $target > 0
            ? min(100, round(($actualTotal / $target) * 100, 1))
            : 0;

        return [
            'ready' => true,
            'target' => $target,
            'actual' => $actualTotal,
            'progress_percentage' => $progress,
            'basis_label' => 'Goal based on the last 7 trading days average',
        ];
    }

    private function buildSystemHealth(
        int $pendingOrdersCount,
        float $averageWaitMinutes,
        bool $hasRecentSales,
        bool $analyticsReady
    ): array {
        $reasons = collect();
        $status = 'healthy';
        $message = 'System operating within normal thresholds';

        if ($pendingOrdersCount > 6) {
            $status = 'risk';
            $reasons->push('Pending queue is above 6 orders');
        } elseif ($pendingOrdersCount > 3) {
            $status = 'slow';
            $reasons->push('Pending queue is building');
        }

        if ($analyticsReady && $averageWaitMinutes >= 12) {
            $status = 'risk';
            $reasons->push('Average wait time is above 12 minutes');
        } elseif ($analyticsReady && $averageWaitMinutes >= 8 && $status !== 'risk') {
            $status = 'slow';
            $reasons->push('Average wait time is trending high');
        }

        if (! $hasRecentSales && $status !== 'risk') {
            $status = 'slow';
            $reasons->push('No sales recorded in the last 30 minutes');
        }

        if ($status === 'risk') {
            $message = 'Immediate attention recommended';
        } elseif ($status === 'slow') {
            $message = 'Some signals need attention';
        }

        if ($reasons->isEmpty()) {
            $reasons->push('Pending volume, wait time, and sales cadence are healthy');
        }

        return [
            'status' => $status,
            'message' => $message,
            'reasons' => $reasons->values(),
        ];
    }

    private function formatPaymentMethod(string $method): string
    {
        return match ($method) {
            Payment::METHOD_E_WALLET => 'E-Wallet',
            Payment::METHOD_CASH => 'Cash',
            Payment::METHOD_CARD => 'Card',
            default => ucfirst(str_replace('_', ' ', $method)),
        };
    }

    private function formatStatus(string $status): string
    {
        return ucfirst(str_replace('_', ' ', $status));
    }
}
