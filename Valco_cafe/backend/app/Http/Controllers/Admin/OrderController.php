<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\ManualOrderCorrectionRequest;
use App\Http\Requests\Admin\UpdateAdminOrderStatusRequest;
use App\Models\Order;
use App\Services\AdminOrderMutationService;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function __construct(private readonly AdminOrderMutationService $mutationService)
    {
    }

    private const ALLOWED_STATUSES = [
        Order::STATUS_PENDING,
        Order::STATUS_PAID,
        Order::STATUS_PREPARING,
        Order::STATUS_READY_FOR_HANDOFF,
        Order::STATUS_READY_FOR_RIDER,
        Order::STATUS_RIDER_READY,
        Order::STATUS_READY,
        Order::STATUS_OUT_FOR_DELIVERY,
        Order::STATUS_DELIVERED,
        Order::STATUS_COMPLETED,
        Order::STATUS_CANCELLED,
    ];

    private const ALLOWED_SOURCES = [
        'mobile_app',
        'kiosk',
        'cashier',
    ];

    private const ALLOWED_ORDER_TYPES = [
        'dine_in',
        'pickup',
        'delivery',
    ];

    public function index(Request $request)
    {
        $validated = $request->validate([
            'status' => ['nullable', 'string', 'in:' . implode(',', self::ALLOWED_STATUSES)],
            'source' => ['nullable', 'string', 'in:' . implode(',', self::ALLOWED_SOURCES)],
            'order_type' => ['nullable', 'string', 'in:' . implode(',', self::ALLOWED_ORDER_TYPES)],
        ]);

        $orders = Order::query()
            ->with([
                'user:id,name,email,phone',
                'rider:id,name,phone',
                'handledBy:id,name',
                'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            ])
            ->when(
                ! empty($validated['status']),
                fn ($query) => $query->where('status', $validated['status'])
            )
            ->when(
                ! empty($validated['source']),
                fn ($query) => $query->where('source', $validated['source'])
            )
            ->when(
                ! empty($validated['order_type']),
                fn ($query) => $query->where('order_type', $validated['order_type'])
            )
            ->orderByDesc('ordered_at')
            ->orderByDesc('id')
            ->get();

        return response()->json([
            'orders' => $orders,
            'filters' => [
                'statuses' => self::ALLOWED_STATUSES,
                'sources' => self::ALLOWED_SOURCES,
                'order_types' => self::ALLOWED_ORDER_TYPES,
            ],
        ]);
    }

    public function show(Order $order)
    {
        return response()->json($order->load([
            'user:id,name,email,phone',
            'rider:id,name,phone',
            'handledBy:id,name',
            'items.menuItem:id,name,category_id',
            'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            'statusLogs.changedBy:id,name',
        ]));
    }

    public function updateStatus(UpdateAdminOrderStatusRequest $request, Order $order)
    {
        $validated = $request->validated();
        $updatedOrder = $this->mutationService->updateStatus(
            $order,
            $validated['status'],
            $validated['remarks'] ?? null,
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }

    public function cancelOrder(ManualOrderCorrectionRequest $request, Order $order)
    {
        $updatedOrder = $this->mutationService->cancelOrder(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }

    public function reversePayment(ManualOrderCorrectionRequest $request, Order $order)
    {
        $updatedOrder = $this->mutationService->reversePayment(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }

    public function voidTransaction(ManualOrderCorrectionRequest $request, Order $order)
    {
        $updatedOrder = $this->mutationService->voidTransaction(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }
}
