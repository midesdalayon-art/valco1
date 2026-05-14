<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Delivery availability flags are intentionally excluded from the MVP schema.
    }

    public function down(): void
    {
        // No-op.
    }
};
