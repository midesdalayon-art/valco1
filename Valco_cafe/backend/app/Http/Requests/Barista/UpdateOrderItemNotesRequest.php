<?php

namespace App\Http\Requests\Barista;

use Illuminate\Foundation\Http\FormRequest;

class UpdateOrderItemNotesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'preparation_notes' => ['required', 'string', 'max:2000'],
        ];
    }
}
