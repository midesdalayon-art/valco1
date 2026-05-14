<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('settings', function (Blueprint $table) {
            if (! Schema::hasColumn('settings', 'notification_sound_source')) {
                $table->string('notification_sound_source', 20)
                    ->default('default')
                    ->after('delivery_fee');
            }

            if (! Schema::hasColumn('settings', 'notification_sound_preset')) {
                $table->string('notification_sound_preset', 20)
                    ->default('bell')
                    ->after('notification_sound_source');
            }

            if (! Schema::hasColumn('settings', 'notification_sound_url')) {
                $table->string('notification_sound_url')->nullable()->after('notification_sound_preset');
            }

            if (! Schema::hasColumn('settings', 'notification_sound_path')) {
                $table->string('notification_sound_path')->nullable()->after('notification_sound_url');
            }
        });

        DB::table('settings')->update([
            'notification_sound_source' => 'default',
            'notification_sound_preset' => 'bell',
        ]);
    }

    public function down(): void
    {
        Schema::table('settings', function (Blueprint $table) {
            if (Schema::hasColumn('settings', 'notification_sound_path')) {
                $table->dropColumn('notification_sound_path');
            }
            if (Schema::hasColumn('settings', 'notification_sound_url')) {
                $table->dropColumn('notification_sound_url');
            }
            if (Schema::hasColumn('settings', 'notification_sound_preset')) {
                $table->dropColumn('notification_sound_preset');
            }
            if (Schema::hasColumn('settings', 'notification_sound_source')) {
                $table->dropColumn('notification_sound_source');
            }
        });
    }
};
