<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            if (! Schema::hasColumn('order_items', 'preparation_status')) {
                $table->string('preparation_status', 30)->default('pending')->after('notes');
            }
            if (! Schema::hasColumn('order_items', 'preparation_started_at')) {
                $table->timestamp('preparation_started_at')->nullable()->after('preparation_status');
            }
            if (! Schema::hasColumn('order_items', 'preparation_completed_at')) {
                $table->timestamp('preparation_completed_at')->nullable()->after('preparation_started_at');
            }
            if (! Schema::hasColumn('order_items', 'preparation_notes')) {
                $table->text('preparation_notes')->nullable()->after('preparation_completed_at');
            }
            if (! Schema::hasColumn('order_items', 'is_priority')) {
                $table->boolean('is_priority')->default(false)->after('preparation_notes');
            }
        });

        Schema::table('orders', function (Blueprint $table) {
            if (! Schema::hasColumn('orders', 'preparation_status')) {
                $table->string('preparation_status', 30)->default('pending')->after('notes');
            }
            if (! Schema::hasColumn('orders', 'preparation_started_at')) {
                $table->timestamp('preparation_started_at')->nullable()->after('preparation_status');
            }
            if (! Schema::hasColumn('orders', 'preparation_completed_at')) {
                $table->timestamp('preparation_completed_at')->nullable()->after('preparation_started_at');
            }
        });
    }

    public function down(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            $drops = [];
            foreach ([
                'preparation_status',
                'preparation_started_at',
                'preparation_completed_at',
                'preparation_notes',
                'is_priority',
            ] as $column) {
                if (Schema::hasColumn('order_items', $column)) {
                    $drops[] = $column;
                }
            }
            if ($drops !== []) {
                $table->dropColumn($drops);
            }
        });

        Schema::table('orders', function (Blueprint $table) {
            $drops = [];
            foreach ([
                'preparation_status',
                'preparation_started_at',
                'preparation_completed_at',
            ] as $column) {
                if (Schema::hasColumn('orders', $column)) {
                    $drops[] = $column;
                }
            }
            if ($drops !== []) {
                $table->dropColumn($drops);
            }
        });
    }
};
