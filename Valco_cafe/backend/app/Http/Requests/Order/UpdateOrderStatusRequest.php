<?php

namespace App\Http\Requests\Order;

use Illuminate\Foundation\Http\FormRequest;

class UpdateOrderStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:pending_payment,paid,preparing,ready_for_handoff,ready_for_rider,rider_ready,ready,out_for_delivery,delivered,completed'],
        ];
    }
}
