<?php

namespace Tests\Feature;

use App\Models\ArchiveRecord;
use App\Models\Order;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminUserManagementTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_users_index_includes_customers_and_excludes_archived_accounts(): void
    {
        $admin = $this->createUserWithRole('admin');
        $cashier = $this->createUserWithRole('cashier');
        $customer = $this->createUserWithRole('customer');
        $archivedCustomer = $this->createUserWithRole('customer', isActive: false, name: 'Archived Customer');

        Order::query()->create([
            'order_number' => 'VC-USR-001',
            'user_id' => $customer->id,
            'source' => Order::SOURCE_MOBILE_APP,
            'order_type' => Order::ORDER_TYPE_PICKUP,
            'status' => Order::STATUS_COMPLETED,
            'payment_status' => Order::PAYMENT_STATUS_PAID,
            'subtotal' => 150,
            'delivery_fee' => 0,
            'total' => 150,
            'ordered_at' => now()->subDay(),
            'completed_at' => now()->subHours(20),
        ]);

        ArchiveRecord::query()->create([
            'record_type' => 'user',
            'record_id' => $archivedCustomer->id,
            'title' => $archivedCustomer->name,
            'archived_data' => [
                'user_name' => $archivedCustomer->name,
                'role' => 'Customer',
                'email' => $archivedCustomer->email,
                'status_before_archive' => 'deactivated',
            ],
            'archived_at' => now()->subHour(),
            'reason' => 'Archived for duplicate prevention.',
            'is_restored' => false,
        ]);

        Sanctum::actingAs($admin);

        $response = $this->getJson('/api/admin/users');

        $response->assertOk();

        $users = collect($response->json('users'));
        $this->assertTrue($users->contains(fn (array $user) => ($user['id'] ?? null) === $customer->id && ($user['role']['slug'] ?? null) === 'customer'));
        $this->assertFalse($users->contains(fn (array $user) => ($user['id'] ?? null) === $archivedCustomer->id));

        $archivedUsers = collect($response->json('archived_users'));
        $this->assertTrue($archivedUsers->contains(fn (array $user) => ($user['id'] ?? null) === $archivedCustomer->id));
    }

    public function test_admin_can_archive_and_restore_deactivated_customer_account(): void
    {
        $admin = $this->createUserWithRole('admin');
        $customer = $this->createUserWithRole('customer', isActive: false);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/users/{$customer->id}/archive")
            ->assertOk()
            ->assertJsonPath('id', $customer->id);

        $this->assertDatabaseHas('archive_records', [
            'record_type' => 'user',
            'record_id' => $customer->id,
            'is_restored' => false,
        ]);

        $restoreResponse = $this->patchJson("/api/admin/archive/users/{$customer->id}/restore");
        $restoreResponse->assertOk()
            ->assertJsonPath('id', $customer->id)
            ->assertJsonPath('is_active', false);

        $this->assertDatabaseHas('archive_records', [
            'record_type' => 'user',
            'record_id' => $customer->id,
            'is_restored' => true,
        ]);

        $this->assertDatabaseHas('users', [
            'id' => $customer->id,
            'is_active' => false,
        ]);
    }

    private function createUserWithRole(
        string $slug,
        bool $isActive = true,
        ?string $name = null,
    ): User {
        $role = Role::query()->firstOrCreate(
            ['slug' => $slug],
            ['name' => ucfirst(str_replace('_', ' ', $slug))]
        );

        return User::factory()->create([
            'name' => $name ?? ucfirst(str_replace('_', ' ', $slug)) . ' User',
            'email' => strtolower($slug) . '-' . uniqid() . '@valco.test',
            'role_id' => $role->id,
            'is_active' => $isActive,
        ]);
    }
}
