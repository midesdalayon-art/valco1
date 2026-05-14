<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('deliveries')) {
            return;
        }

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
            if (! Schema::hasColumn('deliveries', 'delivered_at')) {
                $table->timestamp('delivered_at')->nullable()->after('on_the_way_at');
            }
        });
    }

    public function down(): void
    {
        if (! Schema::hasTable('deliveries')) {
            return;
        }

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
};
