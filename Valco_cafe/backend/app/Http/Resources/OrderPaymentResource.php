<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'method' => $this->method,
            'status' => $this->status,
            'amount' => (float) $this->amount,
            'reference_number' => $this->reference_number,
            'checkout_session_id' => $this->checkout_session_id,
            'checkout_url' => $this->checkout_url,
            'wallet_provider' => $this->wallet_provider,
            'cash_received' => $this->cash_received !== null
                ? (float) $this->cash_received
                : null,
            'change_amount' => $this->change_amount !== null
                ? (float) $this->change_amount
                : null,
            'paid_at' => optional($this->paid_at)->toISOString(),
            'created_at' => optional($this->created_at)->toISOString(),
        ];
    }
}
