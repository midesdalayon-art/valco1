<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Config;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PayMongoCheckoutTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_checkout_creates_paymongo_session_for_e_wallet_payment(): void
    {
        $user = $this->createCustomer();
        $category = $this->createCategory();
        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Mocha',
            'description' => 'Chocolate coffee',
            'price' => 180,
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        Config::set('services.paymongo.secret_key', 'sk_test_demo');
        Config::set('services.paymongo.base_url', 'https://api.paymongo.com');
        Config::set('services.paymongo.checkout_payment_method_types', ['gcash']);
        Config::set('services.paymongo.success_url', 'https://example.test/paymongo/success');
        Config::set('services.paymongo.cancel_url', 'https://example.test/paymongo/cancel');

        Http::fake([
            'api.paymongo.com/v1/checkout_sessions' => Http::response([
                'data' => [
                    'id' => 'cs_test_123',
                    'attributes' => [
                        'checkout_url' => 'https://checkout.paymongo.com/cs_test_123',
                        'reference_number' => 'VC202605070001',
                    ],
                ],
            ], 200),
        ]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/checkout', [
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'payment_method' => 'e_wallet',
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 2,
                ],
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('order_id', $response->json('id'))
            ->assertJsonPath('payment_id', $response->json('payments.0.id'))
            ->assertJsonPath('checkout_session_id', 'cs_test_123')
            ->assertJsonPath('checkout_url', 'https://checkout.paymongo.com/cs_test_123')
            ->assertJsonPath('payment_method', 'e_wallet')
            ->assertJsonPath('status', Order::STATUS_PENDING)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_PENDING);

        $orderNumber = (string) $response->json('order_number');
        $recorded = Http::recorded();
        $this->assertCount(1, $recorded);

        [$request] = $recorded[0];
        $payload = json_decode($request->body(), true, 512, JSON_THROW_ON_ERROR);

        $this->assertSame('POST', $request->method());
        $this->assertSame('https://api.paymongo.com/v1/checkout_sessions', (string) $request->url());
        $this->assertTrue($request->hasHeader('Authorization'));
        $this->assertStringStartsWith('Basic ', (string) $request->header('Authorization')[0]);
        $this->assertSame(['gcash'], data_get($payload, 'data.attributes.payment_method_types'));
        $this->assertSame(18000, data_get($payload, 'data.attributes.line_items.0.amount'));
        $this->assertSame('PHP', data_get($payload, 'data.attributes.line_items.0.currency'));
        $this->assertSame($orderNumber, data_get($payload, 'data.attributes.reference_number'));
        $this->assertSame($user->email, data_get($payload, 'data.attributes.billing.email'));
        $this->assertSame(
            'https://example.test/paymongo/success?order='.$orderNumber,
            data_get($payload, 'data.attributes.success_url')
        );
        $this->assertSame(
            'https://example.test/paymongo/cancel?order='.$orderNumber,
            data_get($payload, 'data.attributes.cancel_url')
        );

        $this->assertDatabaseHas('orders', [
            'user_id' => $user->id,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'total' => 360,
        ]);

        $this->assertDatabaseHas('payments', [
            'method' => Payment::METHOD_E_WALLET,
            'status' => Payment::STATUS_PENDING,
            'checkout_session_id' => 'cs_test_123',
        ]);
    }

    public function test_customer_checkout_surfaces_paymongo_failure_details(): void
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

        Config::set('services.paymongo.secret_key', 'sk_test_demo');
        Config::set('services.paymongo.base_url', 'https://api.paymongo.com');
        Config::set('services.paymongo.checkout_payment_method_types', ['gcash']);

        Http::fake([
            'api.paymongo.com/v1/checkout_sessions' => Http::response([
                'errors' => [
                    [
                        'detail' => 'The payment_method_types field contains an unsupported value.',
                    ],
                ],
            ], 400),
        ]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/checkout', [
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'payment_method' => 'e_wallet',
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 1,
                ],
            ],
        ]);

        $response->assertStatus(502)
            ->assertJsonPath('paymongo_status', 400);

        $this->assertStringContainsString(
            'The payment_method_types field contains an unsupported value.',
            (string) $response->json('message')
        );

        $this->assertDatabaseHas('payments', [
            'method' => Payment::METHOD_E_WALLET,
            'status' => Payment::STATUS_FAILED,
        ]);

        $this->assertDatabaseHas('orders', [
            'user_id' => $user->id,
            'payment_status' => Order::PAYMENT_STATUS_FAILED,
        ]);
    }

    public function test_paymongo_webhook_marks_checkout_as_paid(): void
    {
        $user = $this->createCustomer();
        $order = Order::query()->create([
            'order_number' => 'VC202605070002',
            'user_id' => $user->id,
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'guest_name' => $user->name,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'ordered_at' => now(),
        ]);

        $payment = $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 180,
            'status' => Payment::STATUS_PENDING,
            'reference_number' => 'VC202605070002',
            'checkout_session_id' => 'cs_test_456',
            'checkout_url' => 'https://checkout.paymongo.com/cs_test_456',
            'wallet_provider' => 'gcash',
        ]);

        Config::set('services.paymongo.webhook_secret', 'whsec_test_secret');

        $payload = [
            'data' => [
                'attributes' => [
                    'type' => 'checkout_session.payment.paid',
                    'data' => [
                        'id' => 'cs_test_456',
                        'attributes' => [
                            'reference_number' => 'VC202605070002',
                            'payment_method_used' => 'gcash',
                        ],
                    ],
                ],
            ],
        ];
        $rawPayload = json_encode($payload, JSON_UNESCAPED_SLASHES);
        $timestamp = '1710000000';
        $signature = 't='.$timestamp.',te='.hash_hmac(
            'sha256',
            $timestamp.'.'.$rawPayload,
            'whsec_test_secret'
        ).',li=';

        $response = $this->call(
            'POST',
            '/api/webhooks/paymongo',
            [],
            [],
            [],
            [
                'CONTENT_TYPE' => 'application/json',
                'HTTP_PAYMONGO_SIGNATURE' => $signature,
            ],
            $rawPayload
        );

        $response->assertOk()
            ->assertJsonPath('message', 'SUCCESS');

        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => Payment::STATUS_PAID,
            'wallet_provider' => 'gcash',
        ]);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
        ]);
    }

    public function test_paymongo_success_return_syncs_paid_checkout_before_redirecting(): void
    {
        $user = $this->createCustomer();
        $order = Order::query()->create([
            'order_number' => 'VC202605070003',
            'user_id' => $user->id,
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'guest_name' => $user->name,
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'ordered_at' => now(),
        ]);

        $payment = $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 180,
            'status' => Payment::STATUS_PENDING,
            'reference_number' => 'VC202605070003',
            'checkout_session_id' => 'cs_test_789',
            'checkout_url' => 'https://checkout.paymongo.com/cs_test_789',
            'wallet_provider' => 'gcash',
        ]);

        Config::set('services.paymongo.secret_key', 'sk_test_demo');
        Config::set('services.paymongo.base_url', 'https://api.paymongo.com');
        Config::set('services.paymongo.return_url', 'http://localhost:58059/');

        Http::fake([
            'api.paymongo.com/v1/checkout_sessions/cs_test_789' => Http::response([
                'data' => [
                    'id' => 'cs_test_789',
                    'attributes' => [
                        'reference_number' => 'VC202605070003',
                        'status' => 'active',
                        'payments' => [
                            [
                                'id' => 'pay_test_789',
                                'attributes' => [
                                    'status' => 'paid',
                                    'source' => [
                                        'type' => 'gcash',
                                    ],
                                ],
                            ],
                        ],
                        'payment_intent' => [
                            'attributes' => [
                                'status' => 'succeeded',
                            ],
                        ],
                    ],
                ],
            ], 200),
        ]);

        $response = $this->get('/paymongo/success?order='.$order->order_number);

        $response->assertRedirect('http://localhost:58059/');

        $this->assertDatabaseHas('payments', [
            'id' => $payment->id,
            'status' => Payment::STATUS_PAID,
            'wallet_provider' => 'gcash',
        ]);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
        ]);
    }

    public function test_paymongo_return_routes_redirect_back_to_homepage(): void
    {
        Config::set('services.paymongo.return_url', 'http://localhost:58059/');

        $successResponse = $this->get('/paymongo/success');
        $successResponse->assertRedirect('http://localhost:58059/');

        $cancelResponse = $this->get('/paymongo/cancel');
        $cancelResponse->assertRedirect('http://localhost:58059/');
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
