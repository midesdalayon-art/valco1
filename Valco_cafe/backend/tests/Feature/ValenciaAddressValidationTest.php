<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ValenciaAddressValidationTest extends TestCase
{
    use RefreshDatabase;

    public function test_auth_profile_saves_valencia_only_address_fields(): void
    {
        $user = $this->createCustomer();
        Sanctum::actingAs($user);

        $response = $this->patchJson('/api/auth/profile', [
            'name' => 'Valencia Customer',
            'phone' => '09171234567',
            'location_type' => 'home',
            'address_line' => 'Purok 5, Poblacion, Valencia City, Bukidnon',
            'address_city' => 'Valencia City',
        ]);

        $response->assertOk()
            ->assertJsonPath('location_type', 'home')
            ->assertJsonPath('address_line', 'Purok 5, Poblacion, Valencia City, Bukidnon')
            ->assertJsonPath('address_city', 'Valencia City');

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'location_type' => 'home',
            'address_line' => 'Purok 5, Poblacion, Valencia City, Bukidnon',
            'address_city' => 'Valencia City',
        ]);
    }

    public function test_customer_addresses_reject_outside_valencia_city(): void
    {
        $user = $this->createCustomer();
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/customer/addresses', [
            'label' => 'Home',
            'contact_name' => 'Customer',
            'contact_phone' => '09171234567',
            'full_address' => 'Malaybalay City, Bukidnon',
            'delivery_notes' => null,
            'is_default' => true,
        ]);

        $response->assertStatus(422)
            ->assertJsonPath('message', 'Please select an address within Valencia City, Bukidnon only.');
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
}
