<?php

namespace App\Http\Requests\Admin;

use Illuminate\Foundation\Http\FormRequest;

class SaveAdminSettingsWorkspaceRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $businessHours = $this->input('business_hours');

        if (is_string($businessHours) && trim($businessHours) !== '') {
            $decoded = json_decode($businessHours, true);

            if (json_last_error() === JSON_ERROR_NONE) {
                $this->merge([
                    'business_hours' => $decoded,
                ]);
            }
        }
    }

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
            'address' => ['sometimes', 'nullable', 'string'],
            'business_hours' => ['nullable', 'array'],
            'delivery_fee' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'notification_sound_source' => ['nullable', 'in:default,custom'],
            'notification_sound_preset' => ['nullable', 'in:bell,chime,alert'],
            'notification_sound_url' => ['nullable', 'string', 'max:255'],
            'notification_sound_file' => [
                'nullable',
                'file',
                'mimetypes:audio/mpeg,audio/mp3',
                'max:2048',
            ],
            'our_story_title' => ['required', 'string', 'max:255'],
            'our_story_label' => ['required', 'string', 'max:120'],
            'our_story_description_paragraph_1' => ['required', 'string'],
            'our_story_description_paragraph_2' => ['required', 'string'],
            'our_story_image_alt_text' => ['required', 'string', 'max:255'],
            'our_story_image' => [
                'nullable',
                'file',
                'mimes:jpg,jpeg,png,webp',
                'max:5120',
            ],
        ];
    }
}
