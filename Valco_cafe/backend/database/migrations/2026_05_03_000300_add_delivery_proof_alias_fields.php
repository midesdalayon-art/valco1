<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            if (! Schema::hasColumn('orders', 'delivered_receiver_name')) {
                $table->string('delivered_receiver_name')->nullable()->after('proof_of_delivery_recipient');
            }
            if (! Schema::hasColumn('orders', 'delivery_proof_note')) {
                $table->text('delivery_proof_note')->nullable()->after('delivered_receiver_name');
            }
            if (! Schema::hasColumn('orders', 'delivery_proof_photo_url')) {
                $table->string('delivery_proof_photo_url')->nullable()->after('delivery_proof_note');
            }
        });

        if (Schema::hasTable('deliveries')) {
            Schema::table('deliveries', function (Blueprint $table) {
                if (! Schema::hasColumn('deliveries', 'delivered_receiver_name')) {
                    $table->string('delivered_receiver_name')->nullable()->after('proof_of_delivery_receiver_name');
                }
                if (! Schema::hasColumn('deliveries', 'delivery_proof_note')) {
                    $table->text('delivery_proof_note')->nullable()->after('delivered_receiver_name');
                }
                if (! Schema::hasColumn('deliveries', 'delivery_proof_photo_url')) {
                    $table->string('delivery_proof_photo_url')->nullable()->after('delivery_proof_note');
                }
            });
        }
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            foreach ([
                'delivery_proof_photo_url',
                'delivery_proof_note',
                'delivered_receiver_name',
            ] as $column) {
                if (Schema::hasColumn('orders', $column)) {
                    $table->dropColumn($column);
                }
            }
        });

        if (Schema::hasTable('deliveries')) {
            Schema::table('deliveries', function (Blueprint $table) {
                foreach ([
                    'delivery_proof_photo_url',
                    'delivery_proof_note',
                    'delivered_receiver_name',
                ] as $column) {
                    if (Schema::hasColumn('deliveries', $column)) {
                        $table->dropColumn($column);
                    }
                }
            });
        }
    }
};
