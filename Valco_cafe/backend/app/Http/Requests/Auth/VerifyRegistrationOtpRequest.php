<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class VerifyRegistrationOtpRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            // Match the signup form cap so long phone numbers are rejected
            // before they reach the database.
            'phone' => ['nullable', 'string', 'regex:/^\d+$/', 'max:11', Rule::unique('users', 'phone')],
            'role_slug' => ['nullable', 'in:customer,delivery_rider'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'password_confirmation' => ['required', 'string', 'min:8'],
            'device_name' => ['nullable', 'string', 'max:100'],
            'otp' => ['required', 'digits:6'],
        ];
    }
}
