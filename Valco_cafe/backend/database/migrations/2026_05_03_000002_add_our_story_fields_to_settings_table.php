<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('settings', function (Blueprint $table) {
            if (! Schema::hasColumn('settings', 'our_story_title')) {
                $table->string('our_story_title', 255)->nullable()->after('delivery_fee');
            }

            if (! Schema::hasColumn('settings', 'our_story_label')) {
                $table->string('our_story_label', 120)->nullable()->after('our_story_title');
            }

            if (! Schema::hasColumn('settings', 'our_story_description_1')) {
                $table->text('our_story_description_1')->nullable()->after('our_story_label');
            }

            if (! Schema::hasColumn('settings', 'our_story_description_2')) {
                $table->text('our_story_description_2')->nullable()->after('our_story_description_1');
            }

            if (! Schema::hasColumn('settings', 'our_story_image_path')) {
                $table->string('our_story_image_path')->nullable()->after('our_story_description_2');
            }

            if (! Schema::hasColumn('settings', 'our_story_image_alt_text')) {
                $table->string('our_story_image_alt_text', 255)->nullable()->after('our_story_image_path');
            }
        });
    }

    public function down(): void
    {
        Schema::table('settings', function (Blueprint $table) {
            $columns = [
                'our_story_title',
                'our_story_label',
                'our_story_description_1',
                'our_story_description_2',
                'our_story_image_path',
                'our_story_image_alt_text',
            ];

            foreach ($columns as $column) {
                if (Schema::hasColumn('settings', $column)) {
                    $table->dropColumn($column);
                }
            }
        });
    }
};
