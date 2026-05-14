<?php

namespace App\Services;

use App\Models\ArchiveRecord;
use App\Models\Order;
use App\Models\Payment;
use App\Models\StaffLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Symfony\Component\HttpFoundation\Response;

class AdminOrderMutationService
{
    public function updateStatus(Order $order, string $nextStatus, ?string $remarks, ?int $userId): Order
    {
        return DB::transaction(function () use ($order, $nextStatus, $remarks, $userId) {
            $lockedOrder = Order::query()
                ->with($this->relations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            if ($lockedOrder->isAdminFinalized()) {
                abort(response()->json([
                    'message' => 'This order is finalized and cannot be updated.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $currentStatus = $lockedOrder->status;
            $payload = ['status' => $nextStatus];

            if (in_array($nextStatus, Order::FINAL_SUCCESS_STATUSES, true)) {
                $payload['completed_at'] = now();
            } elseif (in_array($currentStatus, Order::FINAL_SUCCESS_STATUSES, true)) {
                $payload['completed_at'] = null;
            }

            if ($nextStatus === Order::STATUS_CANCELLED) {
                $payload['cancelled_at'] = now();
            } elseif ($currentStatus === Order::STATUS_CANCELLED) {
                $payload['cancelled_at'] = null;
            }

            $lockedOrder->update($payload);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => $nextStatus,
                'changed_by' => $userId,
                'remarks' => $remarks,
            ]);

            $this->syncArchiveRecord($lockedOrder, $nextStatus, $userId);

            return $lockedOrder->fresh($this->relations());
        });
    }

    public function cancelOrder(Order $order, string $reason, ?int $userId): Order
    {
        return DB::transaction(function () use ($order, $reason, $userId) {
            $lockedOrder = Order::query()
                ->with($this->relations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            if ($lockedOrder->status === Order::STATUS_CANCELLED) {
                abort(response()->json([
                    'message' => 'Order is already cancelled.',
                ], Response::HTTP_CONFLICT));
            }

            if ($lockedOrder->payment_status === Order::PAYMENT_STATUS_PAID) {
                abort(response()->json([
                    'message' => 'Paid orders must be voided or payment-reversed before cancellation.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $currentStatus = $lockedOrder->status;

            $lockedOrder->update([
                'status' => Order::STATUS_CANCELLED,
                'cancelled_at' => now(),
                'completed_at' => null,
                'locked_by' => null,
                'locked_at' => null,
            ]);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => Order::STATUS_CANCELLED,
                'changed_by' => $userId,
                'remarks' => $reason,
            ]);

            StaffLog::query()->create([
                'user_id' => $userId,
                'order_id' => $lockedOrder->id,
                'action' => 'admin_order_cancelled',
                'meta' => [
                    'reason' => $reason,
                    'from' => $currentStatus,
                    'to' => Order::STATUS_CANCELLED,
                ],
            ]);

            $this->syncArchiveRecord($lockedOrder, Order::STATUS_CANCELLED, $userId, $reason);

            return $lockedOrder->fresh($this->relations());
        });
    }

    public function reversePayment(Order $order, string $reason, ?int $userId): Order
    {
        return DB::transaction(function () use ($order, $reason, $userId) {
            $lockedOrder = Order::query()
                ->with($this->relations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $payment = $lockedOrder->payments()
                ->where('status', Payment::STATUS_PAID)
                ->latest('id')
                ->first();

            if (! $payment) {
                abort(response()->json([
                    'message' => 'There is no paid payment to reverse.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            if (in_array($lockedOrder->status, [
                Order::STATUS_CANCELLED,
                Order::STATUS_COMPLETED,
                Order::STATUS_DELIVERED,
            ], true)) {
                abort(response()->json([
                    'message' => 'Completed, delivered, or cancelled orders must be voided instead of payment-reversed.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $currentStatus = $lockedOrder->status;

            $payment->update([
                'status' => Payment::STATUS_FAILED,
                'paid_at' => null,
            ]);

            $lockedOrder->update([
                'status' => Order::STATUS_PENDING,
                'payment_status' => Order::PAYMENT_STATUS_FAILED,
                'completed_at' => null,
                'cancelled_at' => null,
                'locked_by' => null,
                'locked_at' => null,
            ]);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => Order::STATUS_PENDING,
                'changed_by' => $userId,
                'remarks' => $reason,
            ]);

            StaffLog::query()->create([
                'user_id' => $userId,
                'order_id' => $lockedOrder->id,
                'action' => 'admin_payment_reversed',
                'meta' => [
                    'reason' => $reason,
                    'payment_id' => $payment->id,
                    'from_status' => $currentStatus,
                    'to_status' => Order::STATUS_PENDING,
                ],
            ]);

            $this->syncArchiveRecord($lockedOrder, Order::STATUS_PENDING, $userId);

            return $lockedOrder->fresh($this->relations());
        });
    }

    public function voidTransaction(Order $order, string $reason, ?int $userId): Order
    {
        return DB::transaction(function () use ($order, $reason, $userId) {
            $lockedOrder = Order::query()
                ->with($this->relations())
                ->lockForUpdate()
                ->findOrFail($order->id);

            $payment = $lockedOrder->payments()
                ->where('status', Payment::STATUS_PAID)
                ->latest('id')
                ->first();

            if (! $payment) {
                abort(response()->json([
                    'message' => 'There is no paid transaction to void.',
                ], Response::HTTP_UNPROCESSABLE_ENTITY));
            }

            $currentStatus = $lockedOrder->status;

            $payment->update([
                'status' => Payment::STATUS_FAILED,
                'paid_at' => null,
            ]);

            $lockedOrder->update([
                'status' => Order::STATUS_CANCELLED,
                'payment_status' => Order::PAYMENT_STATUS_FAILED,
                'cancelled_at' => now(),
                'completed_at' => null,
                'locked_by' => null,
                'locked_at' => null,
            ]);

            $lockedOrder->statusLogs()->create([
                'from_status' => $currentStatus,
                'to_status' => Order::STATUS_CANCELLED,
                'changed_by' => $userId,
                'remarks' => $reason,
            ]);

            StaffLog::query()->create([
                'user_id' => $userId,
                'order_id' => $lockedOrder->id,
                'action' => 'admin_transaction_voided',
                'meta' => [
                    'reason' => $reason,
                    'payment_id' => $payment->id,
                    'from_status' => $currentStatus,
                    'to_status' => Order::STATUS_CANCELLED,
                ],
            ]);

            $this->syncArchiveRecord($lockedOrder, Order::STATUS_CANCELLED, $userId, $reason);

            return $lockedOrder->fresh($this->relations());
        });
    }

    private function syncArchiveRecord(Order $order, string $finalStatus, ?int $userId, ?string $reason = null): void
    {
        if (! Schema::hasTable('archive_records')) {
            return;
        }

        if (in_array($finalStatus, [...Order::FINAL_SUCCESS_STATUSES, Order::STATUS_CANCELLED], true)) {
            $snapshot = [
                'order_number' => $order->order_number,
                'customer_name' => $order->pickup_name
                    ?: $order->guest_name
                    ?: $order->user?->name
                    ?: 'Walk-in customer',
                'order_type' => $order->order_type,
                'payment_status' => $order->payment_status,
                'total' => (float) $order->total,
                'date_ordered' => optional($order->ordered_at)->toIso8601String(),
            ];

            ArchiveRecord::query()->updateOrCreate(
                [
                    'record_type' => 'order',
                    'record_id' => $order->id,
                ],
                [
                    'title' => 'Order ' . $order->order_number,
                    'archived_data' => $snapshot,
                    'final_status' => $finalStatus,
                    'archived_by' => $userId,
                    'archived_at' => in_array($finalStatus, Order::FINAL_SUCCESS_STATUSES, true)
                        ? ($order->completed_at ?? now())
                        : ($order->cancelled_at ?? now()),
                    'reason' => $reason ?: ($finalStatus === Order::STATUS_CANCELLED
                        ? 'Order was cancelled and retained for audit history.'
                        : 'Order reached a final completed state and was retained for reports.'),
                    'is_restored' => false,
                    'restored_by' => null,
                    'restored_at' => null,
                ]
            );

            return;
        }

        ArchiveRecord::query()
            ->where('record_type', 'order')
            ->where('record_id', $order->id)
            ->update([
                'is_restored' => true,
                'restored_by' => $userId,
                'restored_at' => now(),
            ]);
    }

    private function relations(): array
    {
        return [
            'user:id,name,email,phone',
            'rider:id,name,phone',
            'handledBy:id,name',
            'items.menuItem:id,name,category_id',
            'payments:id,order_id,method,status,amount,reference_number,paid_at,created_at,cash_received,change_amount',
            'statusLogs.changedBy:id,name',
        ];
    }
}
