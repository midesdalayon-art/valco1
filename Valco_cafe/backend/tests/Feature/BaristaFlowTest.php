<?php

namespace Tests\Feature;

use App\Models\MenuItem;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Role;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BaristaFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_barista_can_view_queue_and_complete_preparation_flow(): void
    {
        $barista = $this->createUserWithRole('barista');
        $categoryId = \DB::table('categories')->insertGetId([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $menuItem = MenuItem::query()->create([
            'category_id' => $categoryId,
            'name' => 'Cappuccino',
            'description' => 'Espresso with milk foam',
            'price' => 180,
            'is_available' => true,
            'is_active' => true,
        ]);

        $order = Order::query()->create([
            'order_number' => 'VC-BAR-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Cafe Guest',
            'queue_number' => 12,
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'ordered_at' => now()->subMinutes(4),
        ]);

        $item = OrderItem::query()->create([
            'order_id' => $order->id,
            'menu_item_id' => $menuItem->id,
            'item_name' => 'Cappuccino',
            'quantity' => 1,
            'unit_price' => 180,
            'line_total' => 180,
            'preparation_status' => OrderItem::PREPARATION_STATUS_PENDING,
        ]);

        Sanctum::actingAs($barista);

        $this->getJson('/api/barista/dashboard')
            ->assertOk()
            ->assertJsonPath('pending_count', 1)
            ->assertJsonPath('in_progress_count', 0);

        $this->getJson('/api/barista/queue')
            ->assertOk()
            ->assertJsonPath('orders.0.id', $order->id)
            ->assertJsonPath('orders.0.status', 'paid')
            ->assertJsonPath('orders.0.items.0.name', 'Cappuccino');

        $this->patchJson("/api/barista/orders/{$order->id}/status", [
            'status' => 'preparing',
        ])->assertOk();

        $this->patchJson("/api/barista/orders/{$order->id}/status", [
            'status' => 'ready',
        ])
            ->assertOk()
            ->assertJsonPath('status', 'ready');

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_READY_FOR_HANDOFF,
        ]);
    }

    public function test_delivery_order_moves_from_ready_to_delivered_through_rider_flow(): void
    {
        $barista = $this->createUserWithRole('barista');
        $cashier = $this->createUserWithRole('cashier');
        $rider = $this->createUserWithRole('delivery_rider');
        $categoryId = \DB::table('categories')->insertGetId([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $menuItem = MenuItem::query()->create([
            'category_id' => $categoryId,
            'name' => 'Latte',
            'description' => 'Milk coffee',
            'price' => 190,
            'is_available' => true,
            'is_active' => true,
        ]);

        $order = Order::query()->create([
            'order_number' => 'VC-DEL-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Delivery Guest',
            'delivery_address' => '123 Delivery Street',
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 190,
            'delivery_fee' => 0,
            'total' => 190,
            'ordered_at' => now()->subMinutes(6),
        ]);

        $item = OrderItem::query()->create([
            'order_id' => $order->id,
            'menu_item_id' => $menuItem->id,
            'item_name' => 'Latte',
            'quantity' => 1,
            'unit_price' => 190,
            'line_total' => 190,
            'preparation_status' => OrderItem::PREPARATION_STATUS_PENDING,
        ]);

        Sanctum::actingAs($barista);

        $this->patchJson("/api/barista/orders/{$order->id}/status", [
            'status' => 'preparing',
        ])->assertOk();

        $this->patchJson("/api/barista/orders/{$order->id}/status", [
            'status' => 'ready',
        ])->assertOk();

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_READY_FOR_HANDOFF,
        ]);

        Sanctum::actingAs($cashier);

        $this->patchJson("/api/orders/{$order->id}/status", [
            'status' => Order::STATUS_READY_FOR_RIDER,
        ])->assertOk()
            ->assertJsonPath('status', Order::STATUS_READY_FOR_RIDER);

        Sanctum::actingAs($rider);

        $this->patchJson("/api/delivery/orders/{$order->id}/accept")->assertOk();
        $this->patchJson("/api/delivery/orders/{$order->id}/picked-up")->assertOk();
        $this->patchJson("/api/delivery/orders/{$order->id}/on-the-way")->assertOk();
        $this->patchJson("/api/delivery/orders/{$order->id}/delivered", [
            'receiver_name' => 'Customer',
            'proof_photo' => UploadedFile::fake()->image('proof.jpg'),
        ])->assertOk();

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_COMPLETED,
            'delivery_status' => Order::DELIVERY_STATUS_DELIVERED,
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
