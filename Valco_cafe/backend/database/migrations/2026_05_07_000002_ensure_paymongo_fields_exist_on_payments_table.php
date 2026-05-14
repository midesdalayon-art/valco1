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
            if (! Schema::hasColumn('payments', 'checkout_session_id')) {
                $table->string('checkout_session_id')
                    ->nullable()
                    ->index()
                    ->after('reference_number');
            }

            if (! Schema::hasColumn('payments', 'checkout_url')) {
                $table->text('checkout_url')
                    ->nullable()
                    ->after(Schema::hasColumn('payments', 'checkout_session_id')
                        ? 'checkout_session_id'
                        : 'reference_number');
            }

            if (! Schema::hasColumn('payments', 'wallet_provider')) {
                $table->string('wallet_provider', 50)
                    ->nullable()
                    ->after(Schema::hasColumn('payments', 'checkout_url')
                        ? 'checkout_url'
                        : (Schema::hasColumn('payments', 'checkout_session_id')
                            ? 'checkout_session_id'
                            : 'reference_number'));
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

            if (Schema::hasColumn('payments', 'wallet_provider')) {
                $drop[] = 'wallet_provider';
            }

            if (Schema::hasColumn('payments', 'checkout_url')) {
                $drop[] = 'checkout_url';
            }

            if (Schema::hasColumn('payments', 'checkout_session_id')) {
                $drop[] = 'checkout_session_id';
            }

            if ($drop !== []) {
                $table->dropColumn($drop);
            }
        });
    }
};
