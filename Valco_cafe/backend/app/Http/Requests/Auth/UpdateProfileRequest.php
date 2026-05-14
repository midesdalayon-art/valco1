<?php

namespace App\Http\Requests\Auth;

use App\Rules\WithinValenciaCityAddress;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:255'],
            'phone' => ['nullable', 'string', 'max:40', Rule::unique('users', 'phone')->ignore($this->user()?->id)],
            'location_type' => ['nullable', 'string', Rule::in(['home', 'work'])],
            'address_line' => ['nullable', 'string', 'max:2000', new WithinValenciaCityAddress()],
            'address_city' => ['nullable', 'string', 'max:255', Rule::in(['Valencia City'])],
            'current_password' => ['nullable', 'required_with:new_password', 'current_password'],
            'new_password' => ['nullable', 'string', 'min:8'],
        ];
    }
}
