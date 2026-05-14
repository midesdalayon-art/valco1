<?php

namespace App\Http\Requests\Delivery;

use Illuminate\Foundation\Http\FormRequest;

class UpdateDeliveryNotesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'delivery_notes' => ['required', 'string', 'max:2000'],
            'estimated_delivery_time' => ['nullable', 'date'],
        ];
    }
}
