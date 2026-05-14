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
            if (! Schema::hasColumn('orders', 'locked_by')) {
                $table->foreignId('locked_by')
                    ->nullable()
                    ->after('handled_by_user_id')
                    ->constrained('users')
                    ->nullOnDelete();
            }

            if (! Schema::hasColumn('orders', 'locked_at')) {
                $table->timestamp('locked_at')->nullable()->after('locked_by');
            }
        });

        DB::table('orders')->update([
            'locked_by' => null,
            'locked_at' => null,
        ]);
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            if (Schema::hasColumn('orders', 'locked_by')) {
                $table->dropConstrainedForeignId('locked_by');
            }

            if (Schema::hasColumn('orders', 'locked_at')) {
                $table->dropColumn('locked_at');
            }
        });
    }
};
