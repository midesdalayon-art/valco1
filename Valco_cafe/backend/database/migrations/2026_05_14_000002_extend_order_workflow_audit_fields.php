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
            if (! Schema::hasColumn('orders', 'cashier_id')) {
                $table->foreignId('cashier_id')->nullable()->constrained('users')->nullOnDelete();
            }

            if (! Schema::hasColumn('orders', 'barista_id')) {
                $table->foreignId('barista_id')->nullable()->constrained('users')->nullOnDelete();
            }

            if (! Schema::hasColumn('orders', 'delivery_rider_id')) {
                $table->foreignId('delivery_rider_id')->nullable()->constrained('users')->nullOnDelete();
            }
        });

        DB::table('orders')
            ->whereNull('cashier_id')
            ->whereNotNull('handled_by_user_id')
            ->update(['cashier_id' => DB::raw('handled_by_user_id')]);

        DB::table('orders')
            ->whereNull('delivery_rider_id')
            ->whereNotNull('rider_id')
            ->update(['delivery_rider_id' => DB::raw('rider_id')]);

        Schema::table('orders', function (Blueprint $table) {
            $table->index('cashier_id', 'orders_cashier_id_index');
            $table->index('barista_id', 'orders_barista_id_index');
            $table->index('delivery_rider_id', 'orders_delivery_rider_id_index');
            $table->index(['status', 'payment_status'], 'orders_status_payment_status_index');
        });

        Schema::table('order_status_logs', function (Blueprint $table) {
            if (! Schema::hasColumn('order_status_logs', 'role')) {
                $table->string('role', 50)->nullable();
            }

            if (! Schema::hasColumn('order_status_logs', 'old_status')) {
                $table->string('old_status', 30)->nullable();
            }

            if (! Schema::hasColumn('order_status_logs', 'new_status')) {
                $table->string('new_status', 30)->nullable();
            }

            if (! Schema::hasColumn('order_status_logs', 'changed_at')) {
                $table->timestamp('changed_at')->nullable();
            }
        });

        DB::table('order_status_logs')->update([
            'old_status' => DB::raw('from_status'),
            'new_status' => DB::raw('to_status'),
            'changed_at' => DB::raw('created_at'),
        ]);

        Schema::table('order_status_logs', function (Blueprint $table) {
            $table->index('role', 'order_status_logs_role_index');
            $table->index('changed_at', 'order_status_logs_changed_at_index');
            $table->index(['order_id', 'changed_at'], 'order_status_logs_order_changed_at_index');
        });
    }

    public function down(): void
    {
        Schema::table('order_status_logs', function (Blueprint $table) {
            $table->dropIndex('order_status_logs_order_changed_at_index');
            $table->dropIndex('order_status_logs_changed_at_index');
            $table->dropIndex('order_status_logs_role_index');
            $table->dropColumn(['role', 'old_status', 'new_status', 'changed_at']);
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->dropIndex('orders_status_payment_status_index');
            $table->dropIndex('orders_delivery_rider_id_index');
            $table->dropIndex('orders_barista_id_index');
            $table->dropIndex('orders_cashier_id_index');
            $table->dropConstrainedForeignId('delivery_rider_id');
            $table->dropConstrainedForeignId('barista_id');
            $table->dropConstrainedForeignId('cashier_id');
        });
    }
};
