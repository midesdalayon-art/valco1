<?php

namespace App\Http\Requests\Delivery;

use App\Models\Delivery;
use Illuminate\Foundation\Http\FormRequest;

class IndexDeliveryOrdersRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['nullable', 'string', 'in:' . implode(',', Delivery::STATUSES)],
            'search' => ['nullable', 'string', 'max:100'],
            'today' => ['nullable', 'boolean'],
        ];
    }
}
