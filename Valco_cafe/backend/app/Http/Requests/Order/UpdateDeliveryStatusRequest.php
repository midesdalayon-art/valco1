<?php

namespace App\Http\Requests\Order;

use Illuminate\Foundation\Http\FormRequest;

class UpdateDeliveryStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'action' => ['required', 'in:accept,decline,picked_up,delivered'],
            'proof_of_delivery_note' => ['nullable', 'string', 'max:2000'],
            'proof_of_delivery_photo_url' => ['nullable', 'url', 'max:2000'],
            'proof_of_delivery_recipient' => ['nullable', 'string', 'max:255'],
        ];
    }
}
