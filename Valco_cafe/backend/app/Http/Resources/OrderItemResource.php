<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'menu_item_id' => $this->menu_item_id,
            'item_name' => $this->item_name ?: $this->menuItem?->name,
            'quantity' => (int) $this->quantity,
            'unit_price' => (float) $this->unit_price,
            'line_total' => (float) $this->line_total,
            'notes' => $this->notes,
            'preparation_status' => $this->preparation_status,
            'preparation_started_at' => optional($this->preparation_started_at)->toISOString(),
            'preparation_completed_at' => optional($this->preparation_completed_at)->toISOString(),
            'preparation_notes' => $this->preparation_notes,
            'is_priority' => (bool) ($this->is_priority ?? false),
        ];
    }
}
