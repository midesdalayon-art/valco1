<?php

namespace Tests\Feature;

use App\Models\LoginAttempt;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class AuthLoginThrottlingTest extends TestCase
{
    use RefreshDatabase;

    private const LOGIN_ROUTE = '/api/auth/login';
    private const IP_ONLY_EMAIL_KEY = '';
    private const GENERIC_MESSAGE = 'Invalid email/password or too many attempts. Please try again later.';
    private const WAIT_MESSAGE_PREFIX = 'Please wait ';
    private const TEST_IP = '203.0.113.10';

    public function test_failed_attempts_are_tracked(): void
    {
        $this->createActiveUser();

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'wrong-password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJson(['message' => self::GENERIC_MESSAGE]);

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 1,
        ]);

        $attempt = LoginAttempt::query()->where('email', 'user@example.com')->where('ip_address', self::TEST_IP)->first();
        $this->assertNotNull($attempt?->last_attempt_at);
        $this->assertNull($attempt?->blocked_until);
    }

    public function test_malformed_email_input_is_still_tracked_for_throttling(): void
    {
        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'not-an-email-address',
            'password' => 'wrong-password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJson(['message' => self::GENERIC_MESSAGE]);

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'not-an-email-address',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 1,
        ]);
    }

    public function test_five_failed_attempts_trigger_a_one_minute_block(): void
    {
        $this->createActiveUser();

        for ($attempt = 1; $attempt <= 5; $attempt++) {
            $response = $this->postJson(self::LOGIN_ROUTE, [
                'email' => 'user@example.com',
                'password' => 'wrong-password',
            ], ['REMOTE_ADDR' => self::TEST_IP]);

            $response->assertUnauthorized()
                ->assertJson(['message' => self::GENERIC_MESSAGE]);
        }

        $loginAttempt = LoginAttempt::query()
            ->where('email', 'user@example.com')
            ->where('ip_address', self::TEST_IP)
            ->firstOrFail();

        $this->assertSame(5, $loginAttempt->failed_attempts);
        $this->assertNotNull($loginAttempt->blocked_until);
        $this->assertTrue(
            $loginAttempt->blocked_until->between(now()->addSeconds(50), now()->addSeconds(70))
        );
    }

    public function test_tenth_failed_attempt_triggers_a_five_minute_block(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 9,
            'blocked_until' => null,
            'last_attempt_at' => now()->subMinute(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'wrong-password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJson(['message' => self::GENERIC_MESSAGE]);

        $loginAttempt = LoginAttempt::query()
            ->where('email', 'user@example.com')
            ->where('ip_address', self::TEST_IP)
            ->firstOrFail();

        $this->assertSame(10, $loginAttempt->failed_attempts);
        $this->assertNotNull($loginAttempt->blocked_until);
        $this->assertTrue(
            $loginAttempt->blocked_until->between(now()->addMinutes(5)->subSeconds(10), now()->addMinutes(5)->addSeconds(10))
        );

        Carbon::setTestNow();
    }

    public function test_fifteenth_failed_attempt_triggers_a_fifteen_minute_block(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 14,
            'blocked_until' => null,
            'last_attempt_at' => now()->subMinute(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'wrong-password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJson(['message' => self::GENERIC_MESSAGE]);

        $loginAttempt = LoginAttempt::query()
            ->where('email', 'user@example.com')
            ->where('ip_address', self::TEST_IP)
            ->firstOrFail();

        $this->assertSame(15, $loginAttempt->failed_attempts);
        $this->assertNotNull($loginAttempt->blocked_until);
        $this->assertTrue(
            $loginAttempt->blocked_until->between(now()->addMinutes(15)->subSeconds(10), now()->addMinutes(15)->addSeconds(10))
        );

        Carbon::setTestNow();
    }

    public function test_login_is_rejected_during_the_block(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 5,
            'blocked_until' => now()->addMinute(),
            'last_attempt_at' => now(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJsonPath('retry_after_seconds', 60);

        $this->assertStringStartsWith(
            self::WAIT_MESSAGE_PREFIX,
            $response->json('message')
        );

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 6,
        ]);

        Carbon::setTestNow();
    }

    public function test_blocked_login_response_includes_remaining_wait_time(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 4,
            'blocked_until' => now()->addSeconds(43),
            'last_attempt_at' => now(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJson([
                'retry_after_seconds' => 60,
                'message' => 'Please wait 60 seconds before trying again.',
            ]);

        Carbon::setTestNow();
    }

    public function test_blocked_retry_escalates_to_five_minutes_at_tenth_failure(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 9,
            'blocked_until' => now()->addMinute(),
            'last_attempt_at' => now(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJsonPath('retry_after_seconds', 300)
            ->assertJson([
                'message' => 'Please wait 300 seconds before trying again.',
            ]);

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 10,
        ]);

        Carbon::setTestNow();
    }

    public function test_blocked_retry_escalates_to_fifteen_minutes_at_fifteenth_failure(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 14,
            'blocked_until' => now()->addMinutes(5),
            'last_attempt_at' => now(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJsonPath('retry_after_seconds', 900)
            ->assertJson([
                'message' => 'Please wait 900 seconds before trying again.',
            ]);

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 15,
        ]);

        Carbon::setTestNow();
    }

    public function test_ip_only_throttle_blocks_different_email_from_same_ip(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');

        for ($attempt = 1; $attempt <= 5; $attempt++) {
            $response = $this->postJson(self::LOGIN_ROUTE, [
                'email' => 'first@example.com',
                'password' => 'wrong-password',
            ], ['REMOTE_ADDR' => self::TEST_IP]);

            $response->assertUnauthorized()
                ->assertJson(['message' => self::GENERIC_MESSAGE]);
        }

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'second@example.com',
            'password' => 'wrong-password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertUnauthorized()
            ->assertJsonPath('retry_after_seconds', 60)
            ->assertJson([
                'message' => 'Please wait 60 seconds before trying again.',
            ]);

        $this->assertDatabaseHas('login_attempts', [
            'email' => self::IP_ONLY_EMAIL_KEY,
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 6,
        ]);

        Carbon::setTestNow();
    }

    public function test_login_works_after_the_block_expires(): void
    {
        Carbon::setTestNow('2026-04-29 10:00:00');
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 5,
            'blocked_until' => now()->subSecond(),
            'last_attempt_at' => now()->subMinute(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertOk()
            ->assertJsonStructure(['token', 'token_type', 'user']);

        $this->assertDatabaseHas('login_attempts', [
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 0,
            'blocked_until' => null,
        ]);

        Carbon::setTestNow();
    }

    public function test_successful_login_resets_failed_attempts_and_blocked_until(): void
    {
        $this->createActiveUser();

        LoginAttempt::query()->create([
            'email' => 'user@example.com',
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 3,
            'blocked_until' => now()->subMinute(),
            'last_attempt_at' => now()->subMinute(),
        ]);
        LoginAttempt::query()->create([
            'email' => self::IP_ONLY_EMAIL_KEY,
            'ip_address' => self::TEST_IP,
            'failed_attempts' => 3,
            'blocked_until' => now()->subMinute(),
            'last_attempt_at' => now()->subMinute(),
        ]);

        $response = $this->postJson(self::LOGIN_ROUTE, [
            'email' => 'user@example.com',
            'password' => 'password',
        ], ['REMOTE_ADDR' => self::TEST_IP]);

        $response->assertOk();

        $attempt = LoginAttempt::query()
            ->where('email', 'user@example.com')
            ->where('ip_address', self::TEST_IP)
            ->firstOrFail();

        $this->assertSame(0, $attempt->failed_attempts);
        $this->assertNull($attempt->blocked_until);
        $this->assertNotNull($attempt->last_attempt_at);

        $ipOnlyAttempt = LoginAttempt::query()
            ->where('email', self::IP_ONLY_EMAIL_KEY)
            ->where('ip_address', self::TEST_IP)
            ->firstOrFail();

        $this->assertSame(0, $ipOnlyAttempt->failed_attempts);
        $this->assertNull($ipOnlyAttempt->blocked_until);
        $this->assertNotNull($ipOnlyAttempt->last_attempt_at);
    }

    private function createActiveUser(): User
    {
        $role = Role::query()->create([
            'name' => 'Customer',
            'slug' => 'customer',
        ]);

        return User::factory()->create([
            'email' => 'user@example.com',
            'password' => 'password',
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }
}
