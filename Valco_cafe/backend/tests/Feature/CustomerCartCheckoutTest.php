<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CustomerCartCheckoutTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_can_add_item_to_cart_and_view_hydrated_cart(): void
    {
        $user = $this->createCustomer();
        $category = $this->createCategory();
        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Cappuccino',
            'description' => 'Velvety coffee',
            'price' => 165,
            'image_path' => 'menu-images/cappuccino.jpg',
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/cart/add', [
            'menu_item_id' => $menuItem->id,
            'quantity' => 2,
        ])->assertCreated();

        $this->getJson('/api/cart')
            ->assertOk()
            ->assertJsonPath('items.0.id', $menuItem->id)
            ->assertJsonPath('items.0.name', 'Cappuccino')
            ->assertJsonPath('items.0.quantity', 2)
            ->assertJsonPath('items.0.image_url', asset('storage/menu-images/cappuccino.jpg'));
    }

    public function test_customer_can_checkout_cart_into_pending_order(): void
    {
        $user = $this->createCustomer();
        $category = $this->createCategory();
        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Burger',
            'description' => 'House burger',
            'price' => 220,
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/checkout', [
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'payment_method' => 'cash',
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 3,
                ],
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('status', Order::STATUS_PENDING)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_PENDING)
            ->assertJsonPath('items.0.menu_item_id', $menuItem->id)
            ->assertJsonPath('items.0.quantity', 3);

        $this->assertDatabaseHas('orders', [
            'user_id' => $user->id,
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'status' => Order::STATUS_PENDING,
            'total' => 660,
        ]);

        $this->assertDatabaseHas('order_items', [
            'menu_item_id' => $menuItem->id,
            'quantity' => 3,
            'line_total' => 660,
        ]);
    }

    private function createCustomer(): User
    {
        $role = Role::query()->create([
            'name' => 'Customer',
            'slug' => 'customer',
        ]);

        return User::factory()->create([
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }

    private function createCategory(): Category
    {
        return Category::query()->create([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
        ]);
    }
}
