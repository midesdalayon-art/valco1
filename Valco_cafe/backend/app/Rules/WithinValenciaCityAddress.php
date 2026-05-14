<?php

namespace App\Rules;

use App\Support\ValenciaAddressCatalog;
use Closure;
use Illuminate\Contracts\Validation\ValidationRule;

class WithinValenciaCityAddress implements ValidationRule
{
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! is_string($value) || ! ValenciaAddressCatalog::isAllowedAddress($value)) {
            $fail(ValenciaAddressCatalog::INVALID_MESSAGE);
        }
    }
}
