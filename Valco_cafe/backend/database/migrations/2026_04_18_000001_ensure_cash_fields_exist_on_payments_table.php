<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('payments')) {
            return;
        }

        Schema::table('payments', function (Blueprint $table) {
            if (! Schema::hasColumn('payments', 'cash_received')) {
                $table->decimal('cash_received', 10, 2)
                    ->nullable()
                    ->after('reference_number');
            }

            if (! Schema::hasColumn('payments', 'change_amount')) {
                $table->decimal('change_amount', 10, 2)
                    ->nullable()
                    ->after(Schema::hasColumn('payments', 'cash_received')
                        ? 'cash_received'
                        : 'reference_number');
            }
        });
    }

    public function down(): void
    {
        if (! Schema::hasTable('payments')) {
            return;
        }

        Schema::table('payments', function (Blueprint $table) {
            $drop = [];

            if (Schema::hasColumn('payments', 'change_amount')) {
                $drop[] = 'change_amount';
            }

            if (Schema::hasColumn('payments', 'cash_received')) {
                $drop[] = 'cash_received';
            }

            if ($drop !== []) {
                $table->dropColumn($drop);
            }
        });
    }
};
