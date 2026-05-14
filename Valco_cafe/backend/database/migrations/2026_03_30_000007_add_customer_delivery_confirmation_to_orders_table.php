<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Customer delivery confirmation tracking is intentionally excluded from the MVP schema.
    }

    public function down(): void
    {
        // No-op.
    }
};
