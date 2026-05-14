<?php

namespace App\Http\Requests\Delivery;

use Illuminate\Foundation\Http\FormRequest;

class MarkDeliveredRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'delivery_notes' => ['nullable', 'string', 'max:2000'],
            'proof_note' => ['nullable', 'string', 'max:2000'],
            'proof_of_delivery_note' => ['nullable', 'string', 'max:2000'],
            'receiver_name' => ['required', 'string', 'max:255'],
            'proof_photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ];
    }
}
