<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('archive_records', function (Blueprint $table) {
            $table->id();
            $table->string('record_type', 40);
            $table->unsignedBigInteger('record_id');
            $table->string('title')->nullable();
            $table->jsonb('archived_data');
            $table->string('final_status', 50)->nullable();
            $table->text('reason')->nullable();
            $table->foreignId('archived_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('archived_at');
            $table->foreignId('restored_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('restored_at')->nullable();
            $table->boolean('is_restored')->default(false);
            $table->timestamps();

            $table->index(['record_type', 'record_id', 'is_restored']);
            $table->index(['record_type', 'archived_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('archive_records');
    }
};
