<?php

namespace App\Http\Requests\Cashier;

use Illuminate\Foundation\Http\FormRequest;

class StoreCashierOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'customer_name' => ['nullable', 'string', 'max:255'],
            'customer_phone' => ['nullable', 'string', 'max:40'],
            'customer_notes' => ['nullable', 'string', 'max:2000'],
            'guest_name' => ['nullable', 'string', 'max:255'],
            'guest_phone' => ['nullable', 'string', 'max:40'],
            'pickup_name' => ['nullable', 'string', 'max:255'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'order_type' => ['nullable', 'in:dine_in,pickup'],
            'items' => ['required', 'array', 'min:1'],
            'items.*.menu_item_id' => ['required', 'exists:menu_items,id'],
            'items.*.quantity' => ['required', 'integer', 'min:1'],
            'items.*.notes' => ['nullable', 'string'],
            'payment' => ['nullable', 'array'],
            'payment.method' => ['required_with:payment', 'in:cash,e_wallet'],
            'payment.amount' => ['required_with:payment', 'numeric', 'min:0'],
            'payment.status' => ['nullable', 'in:pending,paid,failed'],
            'payment.reference' => ['nullable', 'string', 'max:255'],
            'payment.cash_received' => ['nullable', 'numeric', 'min:0'],
            'payment.wallet_provider' => ['nullable', 'string', 'max:50'],
        ];
    }
}
