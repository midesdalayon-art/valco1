<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->string('checkout_session_id')->nullable()->index()->after('reference_number');
            $table->text('checkout_url')->nullable()->after('checkout_session_id');
            $table->string('wallet_provider', 50)->nullable()->after('checkout_url');
        });
    }

    public function down(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->dropColumn([
                'checkout_session_id',
                'checkout_url',
                'wallet_provider',
            ]);
        });
    }
};
