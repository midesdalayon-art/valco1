<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // image_path is defined on the base menu_items table for the MVP schema.
    }

    public function down(): void
    {
        // No-op.
    }
};
