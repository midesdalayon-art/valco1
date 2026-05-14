<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('settings')->update([
            'address' => 'Andres Bonifacio Street, Poblacion, Valencia City, 8709 Bukidnon, Philippines',
            'delivery_fee' => 20.00,
            'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        DB::table('settings')->update([
            'address' => 'Valencia City',
            'delivery_fee' => 49.00,
            'updated_at' => now(),
        ]);
    }
};
