<?php

namespace Tests\Feature;

use App\Models\RegistrationOtp;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AuthRegistrationPhoneUniquenessTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_verify_rejects_a_phone_number_that_already_exists(): void
    {
        $this->createCustomerRole();
        $existingUser = User::factory()->create([
            'name' => 'Existing Customer',
            'email' => 'existing@example.com',
            'phone' => '09365528454',
            'role_id' => Role::query()->where('slug', 'customer')->firstOrFail()->id,
        ]);

        RegistrationOtp::query()->create([
            'email' => 'new@example.com',
            'code_hash' => Hash::make('123456'),
            'expires_at' => now()->addMinutes(10),
            'last_sent_at' => now(),
            'attempts' => 0,
        ]);

        $response = $this->postJson('/api/auth/register/verify-otp', [
            'name' => 'Earl',
            'email' => 'new@example.com',
            'phone' => $existingUser->phone,
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'otp' => '123456',
            'role_slug' => 'customer',
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['phone']);

        $this->assertDatabaseMissing('users', [
            'email' => 'new@example.com',
        ]);
    }

    public function test_registration_otp_request_rejects_a_phone_number_that_already_exists(): void
    {
        $this->createCustomerRole();

        User::factory()->create([
            'name' => 'Existing Customer',
            'email' => 'existing@example.com',
            'phone' => '09365528454',
            'role_id' => Role::query()->where('slug', 'customer')->firstOrFail()->id,
        ]);

        $response = $this->postJson('/api/auth/register/request-otp', [
            'name' => 'Earl',
            'email' => 'new@example.com',
            'phone' => '09365528454',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'role_slug' => 'customer',
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['phone']);
    }

    private function createCustomerRole(): Role
    {
        return Role::query()->firstOrCreate(
            ['slug' => 'customer'],
            ['name' => 'Customer']
        );
    }
}
