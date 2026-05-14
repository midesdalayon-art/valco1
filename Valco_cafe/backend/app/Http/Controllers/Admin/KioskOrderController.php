<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\ManualOrderCorrectionRequest;
use App\Http\Requests\Admin\UpdateAdminOrderStatusRequest;
use App\Models\Order;
use App\Services\AdminOrderMutationService;
use Illuminate\Http\Request;

class KioskOrderController extends Controller
{
    public function __construct(private readonly AdminOrderMutationService $mutationService)
    {
    }

    private const ALLOWED_STATUSES = [
        Order::STATUS_PENDING,
        Order::STATUS_PAID,
        Order::STATUS_PREPARING,
        Order::STATUS_READY_FOR_HANDOFF,
        Order::STATUS_RIDER_READY,
        Order::STATUS_READY,
        Order::STATUS_OUT_FOR_DELIVERY,
        Order::STATUS_COMPLETED,
        Order::STATUS_CANCELLED,
    ];

    public function index(Request $request)
    {
        $validated = $request->validate([
            'status' => ['nullable', 'string', 'in:' . implode(',', self::ALLOWED_STATUSES)],
        ]);

        $orders = Order::query()
            ->with([
                'user:id,name,email,phone',
                'handledBy:id,name',
                'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            ])
            ->where('source', 'kiosk')
            ->when(
                ! empty($validated['status']),
                fn ($query) => $query->where('status', $validated['status'])
            )
            ->orderByRaw('queue_number IS NULL')
            ->orderBy('queue_number')
            ->orderByDesc('ordered_at')
            ->get();

        return response()->json([
            'orders' => $orders,
            'filters' => [
                'statuses' => self::ALLOWED_STATUSES,
            ],
        ]);
    }

    public function show(Order $order)
    {
        abort_unless($order->source === 'kiosk', 404);

        return response()->json($order->load([
            'user:id,name,email,phone',
            'handledBy:id,name',
            'items.menuItem:id,name,category_id',
            'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at',
            'statusLogs.changedBy:id,name',
        ]));
    }

    public function updateStatus(UpdateAdminOrderStatusRequest $request, Order $order)
    {
        abort_unless($order->source === 'kiosk', 404);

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
        abort_unless($order->source === 'kiosk', 404);

        $updatedOrder = $this->mutationService->cancelOrder(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }

    public function reversePayment(ManualOrderCorrectionRequest $request, Order $order)
    {
        abort_unless($order->source === 'kiosk', 404);

        $updatedOrder = $this->mutationService->reversePayment(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }

    public function voidTransaction(ManualOrderCorrectionRequest $request, Order $order)
    {
        abort_unless($order->source === 'kiosk', 404);

        $updatedOrder = $this->mutationService->voidTransaction(
            $order,
            $request->validated('reason'),
            $request->user()?->id,
        );

        return response()->json($updatedOrder);
    }
}
