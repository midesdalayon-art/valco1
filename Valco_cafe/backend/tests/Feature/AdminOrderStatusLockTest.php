<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminOrderStatusLockTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_cannot_update_paid_order_status_from_admin_orders_endpoint(): void
    {
        $admin = $this->createUserWithRole('admin');
        $order = Order::query()->create([
            'order_number' => 'VC-LOCK-001',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Paid Order',
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 150,
            'delivery_fee' => 0,
            'total' => 150,
            'ordered_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/orders/{$order->id}/status", [
            'status' => Order::STATUS_PREPARING,
        ])
            ->assertStatus(422)
            ->assertJsonPath('message', 'This order is finalized and cannot be updated.');

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_PAID,
        ]);
    }

    public function test_admin_cannot_update_completed_kiosk_order_status(): void
    {
        $admin = $this->createUserWithRole('admin');
        $order = Order::query()->create([
            'order_number' => 'VC-LOCK-002',
            'source' => Order::SOURCE_KIOSK,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Completed Kiosk Order',
            'status' => Order::STATUS_COMPLETED,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 210,
            'delivery_fee' => 0,
            'total' => 210,
            'ordered_at' => now(),
            'completed_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/kiosk/orders/{$order->id}/status", [
            'status' => Order::STATUS_CANCELLED,
        ])
            ->assertStatus(422)
            ->assertJsonPath('message', 'This order is finalized and cannot be updated.');

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_COMPLETED,
        ]);
    }

    public function test_admin_can_cancel_unpaid_order_with_reason(): void
    {
        $admin = $this->createUserWithRole('admin');
        $order = Order::query()->create([
            'order_number' => 'VC-LOCK-003',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Pending Order',
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 140,
            'delivery_fee' => 0,
            'total' => 140,
            'ordered_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/orders/{$order->id}/cancel", [
            'reason' => 'Customer requested cancellation.',
        ])
            ->assertOk()
            ->assertJsonPath('status', Order::STATUS_CANCELLED);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_CANCELLED,
        ]);
    }

    public function test_admin_can_reverse_paid_order_payment_with_reason(): void
    {
        $admin = $this->createUserWithRole('admin');
        $order = Order::query()->create([
            'order_number' => 'VC-LOCK-004',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Paid Order',
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 200,
            'delivery_fee' => 0,
            'total' => 200,
            'ordered_at' => now(),
        ]);

        $payment = $order->payments()->create([
            'method' => Payment::METHOD_CASH,
            'amount' => 200,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/orders/{$order->id}/reverse-payment", [
            'reason' => 'Payment was applied to the wrong order.',
        ])
            ->assertOk()
            ->assertJsonPath('status', Order::STATUS_PENDING)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_FAILED);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_FAILED,
        ]);

        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => Payment::STATUS_FAILED,
        ]);
    }

    public function test_admin_can_void_paid_transaction_with_reason(): void
    {
        $admin = $this->createUserWithRole('admin');
        $order = Order::query()->create([
            'order_number' => 'VC-LOCK-005',
            'source' => Order::SOURCE_KIOSK,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Voidable Order',
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 175,
            'delivery_fee' => 0,
            'total' => 175,
            'ordered_at' => now(),
        ]);

        $payment = $order->payments()->create([
            'method' => Payment::METHOD_CARD,
            'amount' => 175,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/kiosk/orders/{$order->id}/void-transaction", [
            'reason' => 'Cashier entered the transaction twice.',
        ])
            ->assertOk()
            ->assertJsonPath('status', Order::STATUS_CANCELLED)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_FAILED);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_CANCELLED,
            'payment_status' => Order::PAYMENT_STATUS_FAILED,
        ]);

        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => Payment::STATUS_FAILED,
        ]);
    }

    private function createUserWithRole(string $slug): User
    {
        $role = Role::query()->create([
            'name' => ucfirst(str_replace('_', ' ', $slug)),
            'slug' => $slug,
        ]);

        return User::factory()->create([
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }
}
