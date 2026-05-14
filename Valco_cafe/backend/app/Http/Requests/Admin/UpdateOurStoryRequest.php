<?php

namespace App\Http\Requests\Admin;

use Illuminate\Foundation\Http\FormRequest;

class UpdateOurStoryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => ['nullable', 'string', 'max:255'],
            'label' => ['nullable', 'string', 'max:120'],
            'description_paragraph_1' => ['nullable', 'string'],
            'description_paragraph_2' => ['nullable', 'string'],
            'image_alt_text' => ['nullable', 'string', 'max:255'],
            'image' => [
                'nullable',
                'file',
                'mimes:jpg,jpeg,png,webp',
                'max:5120',
            ],
        ];
    }
}
