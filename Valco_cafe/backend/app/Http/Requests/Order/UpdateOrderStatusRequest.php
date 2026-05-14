<?php

namespace App\Http\Requests\Order;

use App\Models\Order;
use App\Support\OrderWorkflow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateOrderStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', Rule::in([
                Order::STATUS_PENDING,
                Order::STATUS_PAID,
                Order::STATUS_PREPARING,
                Order::STATUS_READY_FOR_HANDOFF,
                Order::STATUS_READY_FOR_RIDER,
                Order::STATUS_RIDER_READY,
                Order::STATUS_READY,
                Order::STATUS_OUT_FOR_DELIVERY,
                Order::STATUS_DELIVERED,
                Order::STATUS_COMPLETED,
                Order::STATUS_CANCELLED,
                ...OrderWorkflow::PUBLIC_STATUSES,
            ])],
        ];
    }

    protected function prepareForValidation(): void
    {
        if ($this->has('status')) {
            $this->merge([
                'status' => OrderWorkflow::normalizeStatus((string) $this->input('status')),
            ]);
        }
    }
}
