<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Config;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DeliveryFeeCalculationTest extends TestCase
{
    use RefreshDatabase;

    public function test_checkout_calculates_a_20_peso_fee_for_each_km_within_valencia_city(): void
    {
        $user = $this->createCustomer();
        $category = $this->createCategory();
        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Americano',
            'description' => 'Hot coffee',
            'price' => 120,
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        Config::set('services.delivery.origin_latitude', 7.9067379);
        Config::set('services.delivery.origin_longitude', 125.091239);
        Config::set('services.delivery.rate_per_km', 20);

        Http::fake([
            'nominatim.openstreetmap.org/search*' => Http::response([
                [
                    'display_name' => 'Customer Street, Valencia City, Bukidnon, Philippines',
                    'lat' => 7.915731116059187,
                    'lon' => 125.091239,
                    'address' => [
                        'city' => 'Valencia City',
                        'state' => 'Bukidnon',
                        'country' => 'Philippines',
                    ],
                ],
            ], 200),
        ]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/checkout', [
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'delivery_address' => 'Customer Street, Valencia City, Bukidnon, Philippines',
            'payment_method' => 'cash',
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 2,
                ],
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('delivery_fee', 20)
            ->assertJsonPath('total', 260);

        $this->assertDatabaseHas('orders', [
            'user_id' => $user->id,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'delivery_fee' => 20.00,
            'total' => 260.00,
        ]);
    }

    public function test_checkout_rejects_delivery_addresses_outside_valencia_city(): void
    {
        $user = $this->createCustomer();
        $category = $this->createCategory();
        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Latte',
            'description' => 'Milk coffee',
            'price' => 150,
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        Http::fake([
            'nominatim.openstreetmap.org/search*' => Http::response([
                [
                    'display_name' => 'Outside Valencia, Cagayan de Oro, Misamis Oriental, Philippines',
                    'lat' => 8.48,
                    'lon' => 124.65,
                    'address' => [
                        'city' => 'Cagayan de Oro',
                        'state' => 'Misamis Oriental',
                        'country' => 'Philippines',
                    ],
                ],
            ], 200),
        ]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/checkout', [
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'delivery_address' => 'Outside Valencia, Cagayan de Oro, Misamis Oriental, Philippines',
            'payment_method' => 'cash',
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 1,
                ],
            ],
        ]);

        $response->assertStatus(422)
            ->assertJsonPath('message', 'Delivery is only available within Valencia City. Please enter a more specific address inside Valencia City, Bukidnon.');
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
