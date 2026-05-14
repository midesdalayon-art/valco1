<?php

namespace Tests\Feature;

use App\Models\MenuItem;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CashierFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_cashier_can_verify_cash_payment_and_order_uses_paid_status(): void
    {
        $cashier = $this->createUserWithRole('cashier');
        $order = Order::query()->create([
            'order_number' => 'VC-TEST-001',
            'source' => Order::SOURCE_CASHIER,
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'guest_name' => 'Walk-in Guest',
            'status' => Order::STATUS_PENDING,
            'payment_status' => Order::PAYMENT_STATUS_PENDING,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'ordered_at' => now(),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_CASH,
            'amount' => 180,
            'status' => Payment::STATUS_PENDING,
        ]);

        Sanctum::actingAs($cashier);

        $response = $this->patchJson("/api/orders/{$order->id}/verify-payment", [
            'method' => Payment::METHOD_CASH,
            'cash_received' => 200,
            'reference' => 'CASH-200',
        ]);

        $response->assertOk()
            ->assertJsonPath('status', Order::STATUS_PAID)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_PAID)
            ->assertJsonPath('payment_method', Payment::METHOD_CASH)
            ->assertJsonPath('payments.0.status', Payment::STATUS_PAID)
            ->assertJsonPath('payments.0.reference_number', 'CASH-200')
            ->assertJsonPath('payments.0.cash_received', 200)
            ->assertJsonPath('payments.0.change_amount', 20);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_PAID,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'handled_by_user_id' => $cashier->id,
        ]);

        $this->assertDatabaseHas('payments', [
            'order_id' => $order->id,
            'status' => Payment::STATUS_PAID,
            'reference_number' => 'CASH-200',
        ]);
    }

    public function test_cashier_can_create_walk_in_pos_order_from_cashier_endpoint(): void
    {
        $cashier = $this->createUserWithRole('cashier');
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
            'name' => 'Americano',
            'description' => 'Hot coffee',
            'price' => 120,
            'is_available' => true,
            'is_active' => true,
        ]);

        Sanctum::actingAs($cashier);

        $response = $this->postJson('/api/cashier/orders', [
            'guest_name' => 'Walk-in Customer',
            'guest_phone' => '09170000011',
            'order_type' => Order::ORDER_TYPE_DINE_IN,
            'items' => [
                [
                    'menu_item_id' => $menuItem->id,
                    'quantity' => 2,
                    'notes' => 'Less ice',
                ],
            ],
            'payment' => [
                'method' => Payment::METHOD_CASH,
                'amount' => 240,
                'status' => Payment::STATUS_PAID,
                'cash_received' => 300,
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('source', Order::SOURCE_CASHIER)
            ->assertJsonPath('order_type', Order::ORDER_TYPE_DINE_IN)
            ->assertJsonPath('status', Order::STATUS_PAID)
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_PAID)
            ->assertJsonPath('payments.0.change_amount', 60)
            ->assertJsonPath('items.0.item_name', 'Americano');
    }

    public function test_public_order_endpoint_rejects_pos_order_channel(): void
    {
        $response = $this->postJson('/api/orders', [
            'order_channel' => 'pos',
            'items' => [],
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['order_channel', 'items']);
    }

    public function test_cashier_can_release_paid_delivery_order_to_rider_queue_from_ready_stage(): void
    {
        $cashier = $this->createUserWithRole('cashier');
        $rider = $this->createUserWithRole('delivery_rider');
        $order = Order::query()->create([
            'order_number' => 'VC-DEL-CASH-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Delivery Guest',
            'delivery_address' => '123 Delivery Street',
            'status' => Order::STATUS_READY,
            'preparation_status' => Order::PREPARATION_STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 220,
            'delivery_fee' => 0,
            'total' => 220,
            'ordered_at' => now()->subMinutes(12),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 220,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now()->subMinutes(10),
        ]);

        Sanctum::actingAs($cashier);

        $this->patchJson("/api/orders/{$order->id}/status", [
            'status' => Order::STATUS_READY_FOR_RIDER,
        ])->assertOk()
            ->assertJsonPath('status', Order::STATUS_READY_FOR_RIDER)
            ->assertJsonPath('delivery_status', Delivery::STATUS_ASSIGNED);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_READY_FOR_RIDER,
            'delivery_status' => Delivery::STATUS_ASSIGNED,
        ]);

        $this->assertDatabaseHas('deliveries', [
            'order_id' => $order->id,
            'status' => Delivery::STATUS_ASSIGNED,
        ]);

        Sanctum::actingAs($rider);

        $this->getJson('/api/delivery/orders?status=assigned')
            ->assertOk()
            ->assertJsonPath('orders.0.order_number', $order->order_number)
            ->assertJsonPath('orders.0.delivery_status', Delivery::STATUS_ASSIGNED)
            ->assertJsonPath('orders.0.order_status', Order::STATUS_READY_FOR_RIDER)
            ->assertJsonPath('orders.0.can_accept', true);
    }

    public function test_cashier_can_mark_barista_ready_pickup_order_ready_for_pickup(): void
    {
        $cashier = $this->createUserWithRole('cashier');
        $order = Order::query()->create([
            'order_number' => 'VC-PICKUP-READY-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'guest_name' => 'Pickup Guest',
            'status' => Order::STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 180,
            'delivery_fee' => 0,
            'total' => 180,
            'prepared_at' => now()->subMinute(),
            'ordered_at' => now()->subMinutes(10),
        ]);

        Sanctum::actingAs($cashier);

        $this->patchJson("/api/orders/{$order->id}/status", [
            'status' => 'ready_for_pickup',
        ])->assertOk()
            ->assertJsonPath('status', Order::STATUS_READY_FOR_HANDOFF)
            ->assertJsonPath('workflow_status', 'ready_for_pickup');

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_READY_FOR_HANDOFF,
            'cashier_id' => $cashier->id,
        ]);

        $this->assertDatabaseHas('order_status_logs', [
            'order_id' => $order->id,
            'from_status' => Order::STATUS_READY,
            'to_status' => Order::STATUS_READY_FOR_HANDOFF,
            'changed_by' => $cashier->id,
            'role' => 'cashier',
        ]);
    }

    public function test_rider_can_open_assigned_delivery_order_detail_before_accepting(): void
    {
        $cashier = $this->createUserWithRole('cashier');
        $rider = $this->createUserWithRole('delivery_rider');
        $order = Order::query()->create([
            'order_number' => 'VC-DEL-DETAIL-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Detail Guest',
            'guest_phone' => '09170000044',
            'delivery_address' => '456 Rider Street',
            'status' => Order::STATUS_READY,
            'preparation_status' => Order::PREPARATION_STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 260,
            'delivery_fee' => 40,
            'total' => 300,
            'ordered_at' => now()->subMinutes(8),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 300,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now()->subMinutes(7),
        ]);

        $order->delivery()->create([
            'rider_id' => null,
            'status' => Delivery::STATUS_ASSIGNED,
            'assigned_at' => now()->subMinutes(5),
        ]);

        Sanctum::actingAs($cashier);
        $this->patchJson("/api/orders/{$order->id}/status", [
            'status' => Order::STATUS_READY_FOR_RIDER,
        ])->assertOk();

        Sanctum::actingAs($rider);

        $this->getJson('/api/delivery/orders?status=assigned')
            ->assertOk()
            ->assertJsonPath('orders.0.id', $order->id);

        $this->getJson("/api/delivery/orders/{$order->id}")
            ->assertOk()
            ->assertJsonPath('id', $order->id)
            ->assertJsonPath('customer_name', 'Detail Guest')
            ->assertJsonPath('customer_phone', '09170000044')
            ->assertJsonPath('delivery_address', '456 Rider Street')
            ->assertJsonPath('payment_status', Order::PAYMENT_STATUS_PAID)
            ->assertJsonPath('delivery_status', Delivery::STATUS_ASSIGNED)
            ->assertJsonPath('can_accept', true);
    }

    public function test_rider_assigned_filter_includes_ready_for_pickup_deliveries(): void
    {
        $rider = $this->createUserWithRole('delivery_rider');
        $order = Order::query()->create([
            'order_number' => 'VC-DEL-READY-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Ready Guest',
            'guest_phone' => '09170000046',
            'delivery_address' => '789 Pickup Street',
            'status' => Order::STATUS_READY_FOR_RIDER,
            'preparation_status' => Order::PREPARATION_STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 260,
            'delivery_fee' => 40,
            'total' => 300,
            'ordered_at' => now()->subMinutes(8),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 300,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now()->subMinutes(7),
        ]);

        $order->delivery()->create([
            'rider_id' => null,
            'status' => 'ready_for_pickup',
            'assigned_at' => now()->subMinutes(5),
        ]);

        Sanctum::actingAs($rider);

        $this->getJson('/api/delivery/orders?status=assigned')
            ->assertOk()
            ->assertJsonPath('orders.0.id', $order->id)
            ->assertJsonPath('orders.0.delivery_status', 'ready_for_pickup')
            ->assertJsonPath('orders.0.can_accept', true);
    }

    public function test_only_first_rider_can_accept_delivery_order(): void
    {
        $firstRider = $this->createUserWithRole('delivery_rider');
        $secondRider = $this->createUserWithRole('delivery_rider');
        $order = Order::query()->create([
            'order_number' => 'VC-DEL-RACE-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Race Guest',
            'guest_phone' => '09170000047',
            'delivery_address' => '123 Lock Street',
            'status' => Order::STATUS_READY_FOR_RIDER,
            'preparation_status' => Order::PREPARATION_STATUS_READY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 320,
            'delivery_fee' => 50,
            'total' => 370,
            'ordered_at' => now()->subMinutes(10),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 370,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now()->subMinutes(9),
        ]);

        $order->delivery()->create([
            'rider_id' => null,
            'status' => Delivery::STATUS_ASSIGNED,
            'assigned_at' => now()->subMinutes(6),
        ]);

        Sanctum::actingAs($firstRider);
        $this->patchJson("/api/delivery/orders/{$order->id}/accept")
            ->assertOk()
            ->assertJsonPath('delivery_status', Delivery::STATUS_ACCEPTED);

        Sanctum::actingAs($secondRider);
        $this->patchJson("/api/delivery/orders/{$order->id}/accept")
            ->assertStatus(409)
            ->assertJsonPath('message', 'This delivery was already taken.');

        $this->assertDatabaseHas('deliveries', [
            'order_id' => $order->id,
            'rider_id' => $firstRider->id,
            'status' => Delivery::STATUS_ACCEPTED,
        ]);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'rider_id' => $firstRider->id,
            'delivery_status' => Delivery::STATUS_ACCEPTED,
        ]);
    }

    public function test_rider_can_upload_proof_photo_when_completing_delivery(): void
    {
        Storage::fake('public');

        $rider = $this->createUserWithRole('delivery_rider');
        $order = Order::query()->create([
            'order_number' => 'VC-DEL-PROOF-001',
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_DELIVERY,
            'guest_name' => 'Proof Guest',
            'guest_phone' => '09170000055',
            'delivery_address' => '789 Delivered Street',
            'status' => Order::STATUS_OUT_FOR_DELIVERY,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'delivery_status' => Delivery::STATUS_ON_THE_WAY,
            'subtotal' => 180,
            'delivery_fee' => 20,
            'total' => 200,
            'ordered_at' => now()->subMinutes(20),
        ]);

        $order->payments()->create([
            'method' => Payment::METHOD_E_WALLET,
            'amount' => 200,
            'status' => Payment::STATUS_PAID,
            'paid_at' => now()->subMinutes(18),
        ]);

        $order->delivery()->create([
            'rider_id' => $rider->id,
            'status' => Delivery::STATUS_ON_THE_WAY,
            'assigned_at' => now()->subMinutes(15),
            'accepted_at' => now()->subMinutes(13),
            'picked_up_at' => now()->subMinutes(10),
            'on_the_way_at' => now()->subMinutes(8),
        ]);

        Sanctum::actingAs($rider);

        $response = $this->post(
            "/api/delivery/orders/{$order->id}/delivered",
            [
                '_method' => 'PATCH',
                'receiver_name' => 'Customer Receiver',
                'proof_note' => 'Left at front desk.',
                'proof_photo' => UploadedFile::fake()->image('proof.png'),
            ],
            ['Accept' => 'application/json'],
        );

        $response->assertOk()
            ->assertJsonPath('delivery_status', Delivery::STATUS_DELIVERED)
            ->assertJsonPath('proof_of_delivery.receiver_name', 'Customer Receiver');

        $photoUrl = $response->json('proof_of_delivery.photo_url');
        $this->assertIsString($photoUrl);
        $this->assertStringContainsString('/storage/delivery-proofs/', $photoUrl);

        $storedPath = str_replace('/storage/', '', parse_url($photoUrl, PHP_URL_PATH) ?? '');
        Storage::disk('public')->assertExists($storedPath);

        $this->assertDatabaseHas('deliveries', [
            'order_id' => $order->id,
            'status' => Delivery::STATUS_DELIVERED,
            'proof_of_delivery_receiver_name' => 'Customer Receiver',
            'delivery_proof_note' => 'Left at front desk.',
        ]);

        $this->assertDatabaseHas('orders', [
            'id' => $order->id,
            'status' => Order::STATUS_COMPLETED,
            'proof_of_delivery_recipient' => 'Customer Receiver',
            'delivery_proof_note' => 'Left at front desk.',
        ]);

        $this->getJson('/api/delivery/orders?status=delivered')
            ->assertOk()
            ->assertJsonPath('orders.0.id', $order->id)
            ->assertJsonPath('orders.0.delivery_status', Delivery::STATUS_DELIVERED)
            ->assertJsonPath('orders.0.order_status', Order::STATUS_COMPLETED)
            ->assertJsonPath('orders.0.delivered_at', fn ($value) => ! empty($value));
    }

    private function createUserWithRole(string $slug): User
    {
        $role = Role::query()->firstOrCreate(
            ['slug' => $slug],
            ['name' => ucfirst(str_replace('_', ' ', $slug))]
        );

        return User::factory()->create([
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }
}
