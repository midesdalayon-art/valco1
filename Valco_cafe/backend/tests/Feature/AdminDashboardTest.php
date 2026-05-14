<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_dashboard_summary_uses_paid_completed_and_active_queue_data_correctly(): void
    {
        $admin = $this->createUserWithRole('admin');

        $completedToday = Order::query()->create([
            'order_number' => 'VC-TEST-100',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Completed Today',
            'status' => Order::STATUS_COMPLETED,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'ordered_at' => now()->subDay(),
            'completed_at' => now(),
        ]);

        $completedToday->payments()->create([
            'method' => Payment::METHOD_CASH,
            'amount' => 180,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now(),
        ]);

        Order::query()->create([
            'order_number' => 'VC-TEST-101',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'guest_name' => 'Pending Today',
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 120,
            'delivery_fee' => 0,
            'total' => 120,
            'ordered_at' => now(),
        ]);

        $paidToday = Order::query()->create([
            'order_number' => 'VC-TEST-102',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Paid Today',
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 220,
            'delivery_fee' => 0,
            'total' => 220,
            'ordered_at' => now(),
        ]);

        $paidToday->payments()->create([
            'method' => Payment::METHOD_CARD,
            'amount' => 220,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now(),
        ]);

        Order::query()->create([
            'order_number' => 'VC-TEST-103',
            'source' => Order::SOURCE_KIOSK,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Ready Queue',
            'status' => Order::STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 160,
            'delivery_fee' => 0,
            'total' => 160,
            'ordered_at' => now()->subDay(),
        ]);

        Sanctum::actingAs($admin);

        $response = $this->getJson('/api/admin/dashboard');

        $response->assertOk()
            ->assertJsonPath('summary.total_orders_today', 2)
            ->assertJsonPath('summary.total_sales_today', 400)
            ->assertJsonPath('summary.average_order_value_today', 200)
            ->assertJsonPath('summary.active_orders_count', 3)
            ->assertJsonPath('summary.completed_orders_count', 1)
            ->assertJsonPath('summary.kiosk_orders_count', 0);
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
