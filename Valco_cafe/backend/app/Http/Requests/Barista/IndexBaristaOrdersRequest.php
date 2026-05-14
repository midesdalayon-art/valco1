<?php

namespace App\Http\Requests\Barista;

use Illuminate\Foundation\Http\FormRequest;

class IndexBaristaOrdersRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['nullable', 'in:pending,preparing,ready'],
            'order_type' => ['nullable', 'in:dine_in,pickup,delivery'],
            'priority' => ['nullable', 'boolean'],
            'search' => ['nullable', 'string', 'max:100'],
        ];
    }
}
