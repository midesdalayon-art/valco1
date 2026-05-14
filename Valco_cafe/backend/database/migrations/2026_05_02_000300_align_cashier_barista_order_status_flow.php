<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            if (! Schema::hasColumn('orders', 'preparation_started_at')) {
                $table->timestamp('preparation_started_at')->nullable()->after('ordered_at');
            }

            if (! Schema::hasColumn('orders', 'prepared_at')) {
                $table->timestamp('prepared_at')->nullable()->after('preparation_started_at');
            }

            if (! Schema::hasColumn('orders', 'completed_at')) {
                $table->timestamp('completed_at')->nullable()->after('prepared_at');
            }
        });

        if (Schema::hasColumn('orders', 'preparation_completed_at') && Schema::hasColumn('orders', 'prepared_at')) {
            DB::statement('UPDATE orders SET prepared_at = COALESCE(prepared_at, preparation_completed_at)');
        }

        DB::table('orders')
            ->where('status', 'pending')
            ->update(['status' => 'pending_payment']);
    }

    public function down(): void
    {
        DB::table('orders')
            ->where('status', 'pending_payment')
            ->update(['status' => 'pending']);
    }
};
