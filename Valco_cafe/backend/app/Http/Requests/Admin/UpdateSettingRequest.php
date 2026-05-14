<?php

namespace App\Http\Requests\Admin;

use Illuminate\Foundation\Http\FormRequest;

class UpdateSettingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'cafe_name' => ['required', 'string', 'max:150'],
            'logo_url' => ['nullable', 'string', 'max:255'],
            'contact_phone' => ['nullable', 'string', 'max:30'],
            'contact_email' => ['nullable', 'email', 'max:150'],
            'address' => ['nullable', 'string'],
            'business_hours' => ['nullable', 'array'],
            'delivery_fee' => ['nullable', 'numeric', 'min:0'],
            'notification_sound_source' => ['nullable', 'in:default,custom'],
            'notification_sound_preset' => ['nullable', 'in:bell,chime,alert'],
            'notification_sound_url' => ['nullable', 'string', 'max:255'],
        ];
    }
}
