<?php
namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RequestPasswordResetCodeRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Http\Requests\Auth\RequestRegistrationOtpRequest;
use App\Http\Requests\Auth\UpdateProfileRequest;
use App\Http\Requests\Auth\VerifyRegistrationOtpRequest;
use App\Mail\RegistrationOtpMail;
use App\Mail\PasswordResetCodeMail;
use App\Models\LoginAttempt;
use App\Models\RegistrationOtp;
use App\Models\Role;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Database\QueryException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;

class AuthController extends Controller
{
    private const REGISTRATION_OTP_EXPIRY_MINUTES = 10;
    private const PASSWORD_RESET_CODE_EXPIRY_MINUTES = 60;
    private const IP_ONLY_EMAIL_KEY = '';
    private const LOGIN_INITIAL_BLOCK_THRESHOLD = 5;
    private const LOGIN_INITIAL_BLOCK_MINUTES = 1;
    private const LOGIN_SECOND_BLOCK_THRESHOLD = 10;
    private const LOGIN_SECOND_BLOCK_MINUTES = 5;
    private const LOGIN_THIRD_BLOCK_THRESHOLD = 15;
    private const LOGIN_THIRD_BLOCK_MINUTES = 15;

    public function register(RegisterRequest $request)
    {
        $validated = $request->validated();
        $roleSlug = $validated['role_slug'] ?? 'customer';
        $role = Role::query()->where('slug', $roleSlug)->first();

        if (! $role) {
            return response()->json([
                'message' => 'The selected registration role is not configured.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = $this->createRegistrationUser($validated, $role->id);

        $token = $user->createToken($validated['device_name'] ?? 'web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => $user,
        ], Response::HTTP_CREATED);
    }

    public function requestRegistrationOtp(RequestRegistrationOtpRequest $request)
    {
        $validated = $request->validated();
        $otpCode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = now()->addMinutes(self::REGISTRATION_OTP_EXPIRY_MINUTES);

        RegistrationOtp::query()->updateOrCreate(
            ['email' => $validated['email']],
            [
                'code_hash' => Hash::make($otpCode),
                'expires_at' => $expiresAt,
                'last_sent_at' => now(),
                'attempts' => 0,
            ],
        );

        Mail::to($validated['email'])->send(
            new RegistrationOtpMail($otpCode, self::REGISTRATION_OTP_EXPIRY_MINUTES),
        );

        return response()->json([
            'message' => 'A verification code has been sent to your email address.',
            'expires_in_minutes' => self::REGISTRATION_OTP_EXPIRY_MINUTES,
        ]);
    }

    public function verifyRegistrationOtp(VerifyRegistrationOtpRequest $request)
    {
        $validated = $request->validated();
        $registrationOtp = RegistrationOtp::query()
            ->where('email', $validated['email'])
            ->first();

        if (! $registrationOtp) {
            return response()->json([
                'message' => 'No verification code request was found for this email.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if ($registrationOtp->expires_at->isPast()) {
            $registrationOtp->delete();

            return response()->json([
                'message' => 'The verification code has expired. Please request a new code.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if (! Hash::check($validated['otp'], $registrationOtp->code_hash)) {
            $registrationOtp->increment('attempts');

            return response()->json([
                'message' => 'The verification code is invalid.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $roleSlug = $validated['role_slug'] ?? 'customer';
        $role = Role::query()->where('slug', $roleSlug)->first();

        if (! $role) {
            return response()->json([
                'message' => 'The selected registration role is not configured.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = $this->createRegistrationUser($validated, $role->id);

        $registrationOtp->delete();

        $token = $user->createToken($validated['device_name'] ?? 'web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => $user,
        ], Response::HTTP_CREATED);
    }

    public function login(LoginRequest $request)
    {
        $credentials = $request->validated();
        $email = mb_strtolower($credentials['email']);
        $ipAddress = $request->ip() ?? 'unknown';
        $emailIpAttempt = LoginAttempt::query()->firstOrNew([
            'email' => $email,
            'ip_address' => $ipAddress,
        ]);
        $ipOnlyAttempt = LoginAttempt::query()->firstOrNew([
            'email' => self::IP_ONLY_EMAIL_KEY,
            'ip_address' => $ipAddress,
        ]);

        if ($this->isAttemptBlocked($emailIpAttempt) || $this->isAttemptBlocked($ipOnlyAttempt)) {
            $this->recordFailedAttempt($emailIpAttempt);
            $this->recordFailedAttempt($ipOnlyAttempt);

            return $this->blockedLoginResponse($emailIpAttempt, $ipOnlyAttempt);
        }

        /** @var User|null $user */
        $user = User::query()->with('role')->where('email', $email)->first();

        if (! $user || ! Hash::check($credentials['password'], $user->password)) {
            $this->recordFailedAttempt($emailIpAttempt);
            $this->recordFailedAttempt($ipOnlyAttempt);

            return response()->json([
                'message' => 'Invalid email/password or too many attempts. Please try again later.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        if (! $user->is_active) {
            return response()->json(['message' => 'This account is inactive. Please contact an admin.'], Response::HTTP_FORBIDDEN);
        }

        $this->resetLoginAttempt($emailIpAttempt);
        $this->resetLoginAttempt($ipOnlyAttempt);

        $token = $user->createToken($credentials['device_name'] ?? 'web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => $user,
        ]);
    }

    public function googleLogin(Request $request)
    {
        $validated = $request->validate([
            'id_token' => ['required', 'string'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ]);

        $clientId = config('services.google.client_id');

        if (! $clientId) {
            return response()->json([
                'message' => 'Google sign-in is not configured.',
            ], Response::HTTP_INTERNAL_SERVER_ERROR);
        }

        $googleResponse = Http::get('https://oauth2.googleapis.com/tokeninfo', [
            'id_token' => $validated['id_token'],
        ]);

        if (! $googleResponse->ok()) {
            return response()->json([
                'message' => 'Google sign-in could not be verified.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $googleUser = $googleResponse->json();

        if (($googleUser['aud'] ?? null) !== $clientId || empty($googleUser['email'])) {
            return response()->json([
                'message' => 'Google sign-in token is not valid for this app.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        if (($googleUser['email_verified'] ?? 'false') !== 'true') {
            return response()->json([
                'message' => 'Your Google email address is not verified.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $role = Role::query()->where('slug', 'customer')->first();

        if (! $role) {
            return response()->json([
                'message' => 'The customer role is not configured.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = User::query()->with('role')->where('email', $googleUser['email'])->first();

        if (! $user) {
            $user = User::query()->create([
                'name' => $googleUser['name'] ?? $googleUser['email'],
                'email' => $googleUser['email'],
                'email_verified_at' => now(),
                'password' => Str::password(32),
                'role_id' => $role->id,
            ])->load('role');
        }

        if (! $user->is_active) {
            return response()->json(['message' => 'This account is inactive. Please contact an admin.'], Response::HTTP_FORBIDDEN);
        }

        $token = $user->createToken($validated['device_name'] ?? 'google_web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => $user->load('role'),
        ]);
    }

    public function facebookLogin(Request $request)
    {
        $validated = $request->validate([
            'access_token' => ['required', 'string'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ]);

        $appId = config('services.facebook.client_id');
        $appSecret = config('services.facebook.client_secret');

        if (! $appId || ! $appSecret) {
            return response()->json([
                'message' => 'Facebook sign-in is not configured.',
            ], Response::HTTP_INTERNAL_SERVER_ERROR);
        }

        $debugResponse = Http::get('https://graph.facebook.com/debug_token', [
            'input_token' => $validated['access_token'],
            'access_token' => "{$appId}|{$appSecret}",
        ]);

        if (! $debugResponse->ok()) {
            return response()->json([
                'message' => 'Facebook sign-in could not be verified.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $debugData = $debugResponse->json('data');

        if (! is_array($debugData) || ($debugData['is_valid'] ?? false) !== true || ($debugData['app_id'] ?? null) != $appId) {
            return response()->json([
                'message' => 'Facebook sign-in token is not valid for this app.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $graphResponse = Http::get('https://graph.facebook.com/me', [
            'fields' => 'id,name,email,picture.width(200)',
            'access_token' => $validated['access_token'],
        ]);

        if (! $graphResponse->ok()) {
            return response()->json([
                'message' => 'Facebook profile could not be loaded.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $facebookUser = $graphResponse->json();
        $email = mb_strtolower((string) ($facebookUser['email'] ?? ''));

        if ($email === '') {
            return response()->json([
                'message' => 'Facebook did not share an email address. Please allow the email permission and try again.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $role = Role::query()->where('slug', 'customer')->first();

        if (! $role) {
            return response()->json([
                'message' => 'The customer role is not configured.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = User::query()->with('role')->where('email', $email)->first();

        if (! $user) {
            $user = User::query()->create([
                'name' => $facebookUser['name'] ?? $email,
                'email' => $email,
                'email_verified_at' => now(),
                'password' => Str::password(32),
                'role_id' => $role->id,
            ])->load('role');
        }

        if (! $user->is_active) {
            return response()->json([
                'message' => 'This account is inactive. Please contact an admin.',
            ], Response::HTTP_FORBIDDEN);
        }

        $token = $user->createToken($validated['device_name'] ?? 'facebook_web')->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => $user->load('role'),
        ]);
    }

    public function requestPasswordResetCode(RequestPasswordResetCodeRequest $request)
    {
        $validated = $request->validated();
        $email = mb_strtolower($validated['email']);
        $user = User::query()->where('email', $email)->first();

        if ($user) {
            $resetCode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

            DB::table('password_reset_tokens')->updateOrInsert(
                ['email' => $email],
                [
                    'token' => Hash::make($resetCode),
                    'created_at' => now(),
                ],
            );

            Mail::to($email)->send(
                new PasswordResetCodeMail($resetCode, self::PASSWORD_RESET_CODE_EXPIRY_MINUTES),
            );
        }

        return response()->json([
            'message' => 'If an account exists for that email address, we sent a password reset code.',
            'expires_in_minutes' => self::PASSWORD_RESET_CODE_EXPIRY_MINUTES,
        ]);
    }

    public function resetPassword(ResetPasswordRequest $request)
    {
        $validated = $request->validated();
        $email = mb_strtolower($validated['email']);
        $resetToken = DB::table('password_reset_tokens')
            ->where('email', $email)
            ->first();

        if (! $resetToken) {
            return response()->json([
                'message' => 'The reset code is invalid or has expired.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $createdAt = $resetToken->created_at ? Carbon::parse($resetToken->created_at) : null;
        if (! $createdAt || $createdAt->addMinutes(self::PASSWORD_RESET_CODE_EXPIRY_MINUTES)->isPast()) {
            DB::table('password_reset_tokens')->where('email', $email)->delete();

            return response()->json([
                'message' => 'The reset code is invalid or has expired. Please request a new code.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        if (! Hash::check($validated['reset_code'], $resetToken->token)) {
            return response()->json([
                'message' => 'The reset code is invalid or has expired.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user = User::query()->where('email', $email)->first();

        if (! $user) {
            DB::table('password_reset_tokens')->where('email', $email)->delete();

            return response()->json([
                'message' => 'The reset code is invalid or has expired.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $user->update([
            'password' => $validated['new_password'],
        ]);

        $user->tokens()->delete();
        DB::table('password_reset_tokens')->where('email', $email)->delete();

        return response()->json([
            'message' => 'Your password has been reset successfully.',
        ]);
    }

    public function logout(Request $request)
    {
        $request->user()?->currentAccessToken()?->delete();

        return response()->json(['message' => 'Logged out successfully.']);
    }

    public function me(Request $request)
    {
        return response()->json($request->user()?->load('role'));
    }

    public function updateProfile(UpdateProfileRequest $request)
    {
        $user = $request->user();
        $validated = $request->validated();

        $payload = [
            'name' => $validated['name'],
            'phone' => $validated['phone'],
            'location_type' => $validated['location_type'] ?? $user->location_type,
            'address_line' => $validated['address_line'] ?? $user->address_line,
            'address_city' => $validated['address_city'] ?? $user->address_city ?? 'Valencia City',
        ];

        if (! empty($validated['new_password'])) {
            $payload['password'] = $validated['new_password'];
        }

        $user->update($payload);

        return response()->json($user->fresh()->load('role'));
    }

    private function blockMinutesForFailedAttempts(int $failedAttempts): ?int
    {
        return match (true) {
            $failedAttempts >= self::LOGIN_THIRD_BLOCK_THRESHOLD => self::LOGIN_THIRD_BLOCK_MINUTES,
            $failedAttempts >= self::LOGIN_SECOND_BLOCK_THRESHOLD => self::LOGIN_SECOND_BLOCK_MINUTES,
            $failedAttempts >= self::LOGIN_INITIAL_BLOCK_THRESHOLD => self::LOGIN_INITIAL_BLOCK_MINUTES,
            default => null,
        };
    }

    private function blockedLoginResponse(LoginAttempt ...$attempts)
    {
        $blockedUntil = collect($attempts)
            ->map(fn (LoginAttempt $attempt) => $attempt->blocked_until)
            ->filter()
            ->max();

        $retryAfterSeconds = max(1, (int) ceil(now()->floatDiffInSeconds($blockedUntil, false)));

        return response()->json([
            'message' => "Please wait {$retryAfterSeconds} seconds before trying again.",
            'retry_after_seconds' => $retryAfterSeconds,
        ], Response::HTTP_UNAUTHORIZED);
    }

    private function isAttemptBlocked(LoginAttempt $attempt): bool
    {
        return $attempt->blocked_until?->isFuture() ?? false;
    }

    private function recordFailedAttempt(LoginAttempt $attempt): void
    {
        $failedAttempts = $attempt->exists ? $attempt->failed_attempts + 1 : 1;
        $blockMinutes = $this->blockMinutesForFailedAttempts($failedAttempts);

        $attempt->fill([
            'failed_attempts' => $failedAttempts,
            'last_attempt_at' => now(),
            'blocked_until' => $blockMinutes !== null
                ? now()->addMinutes($blockMinutes)
                : null,
        ])->save();
    }

    private function resetLoginAttempt(LoginAttempt $attempt): void
    {
        if (! $attempt->exists) {
            return;
        }

        $attempt->fill([
            'failed_attempts' => 0,
            'blocked_until' => null,
            'last_attempt_at' => now(),
        ])->save();
    }

    /**
     * Create a registration user while translating unique constraint races into validation errors.
     */
    private function createRegistrationUser(array $validated, int $roleId): User
    {
        try {
            return User::query()->create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'phone' => $validated['phone'] ?? null,
                'password' => $validated['password'],
                'role_id' => $roleId,
            ])->load('role');
        } catch (QueryException $exception) {
            if (! $this->isUniqueConstraintViolation($exception)) {
                throw $exception;
            }

            $messages = [];

            if (str_contains($exception->getMessage(), 'users_phone_unique')) {
                $messages['phone'] = 'This phone number is already registered.';
            }

            if (str_contains($exception->getMessage(), 'users_email_unique')) {
                $messages['email'] = 'The email has already been taken.';
            }

            throw ValidationException::withMessages($messages ?: [
                'phone' => 'This phone number is already registered.',
            ]);
        }
    }

    private function isUniqueConstraintViolation(QueryException $exception): bool
    {
        return ($exception->errorInfo[0] ?? null) === '23505'
            || $exception->getCode() === '23505';
    }
}
