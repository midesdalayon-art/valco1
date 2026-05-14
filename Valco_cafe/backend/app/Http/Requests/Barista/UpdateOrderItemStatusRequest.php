<?php

namespace App\Http\Requests\Barista;

use App\Models\OrderItem;
use Illuminate\Foundation\Http\FormRequest;

class UpdateOrderItemStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:' . implode(',', OrderItem::PREPARATION_STATUSES)],
        ];
    }
}
