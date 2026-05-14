<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CustomerRewardsTest extends TestCase
{
    use RefreshDatabase;

    public function test_paid_order_awards_one_loyalty_point_to_the_customer(): void
    {
        $customer = $this->createUserWithRole('customer');
        $cashier = $this->createUserWithRole('cashier');

        $order = Order::query()->create([
            'order_number' => 'VC-LOYALTY-001',
            'user_id' => $customer->id,
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'guest_name' => $customer->name,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 150,
            'delivery_fee' => 0,
            'total' => 150,
            'ordered_at' => now()->subMinutes(10),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_CASH,
            'amount' => 150,
            'status' => Payment::STATUS_PENDING,
        ]);

        Sanctum::actingAs($cashier);

        $this->patchJson("/api/orders/{$order->id}/verify-payment", [
            'method' => Payment::METHOD_CASH,
            'cash_received' => 150,
            'reference' => 'CASH-150',
        ])->assertOk();

        $this->assertDatabaseHas('loyalty_transactions', [
            'order_id' => $order->id,
            'user_id' => $customer->id,
            'type' => 'order_payment_reward',
            'points' => 1,
        ]);

        Sanctum::actingAs($customer);

        $this->getJson('/api/customer/overview')
            ->assertOk()
            ->assertJsonPath('summary.loyalty_points', 1);
    }

    private function createUserWithRole(string $slug): User
    {
        $role = Role::query()->firstOrCreate(
            ['slug' => $slug],
            ['name' => ucfirst(str_replace('_', ' ', $slug))],
        );

        return User::factory()->create([
            'name' => ucfirst(str_replace('_', ' ', $slug)) . ' User',
            'email' => strtolower($slug) . '-' . uniqid() . '@valco.test',
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }
}
