<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'address_line')) {
                $table->string('address_line')->nullable()->after('phone');
            }
            if (! Schema::hasColumn('users', 'address_city')) {
                $table->string('address_city')->nullable()->after('address_line');
            }
            if (! Schema::hasColumn('users', 'schedule')) {
                $table->json('schedule')->nullable()->after('address_city');
            }
            if (! Schema::hasColumn('users', 'is_online_for_delivery')) {
                $table->boolean('is_online_for_delivery')->default(false)->after('schedule');
            }
        });

        Schema::table('orders', function (Blueprint $table) {
            if (! Schema::hasColumn('orders', 'delivery_status')) {
                $table->string('delivery_status', 30)->nullable()->after('notes');
            }
            if (! Schema::hasColumn('orders', 'assigned_at')) {
                $table->timestamp('assigned_at')->nullable()->after('delivery_status');
            }
            if (! Schema::hasColumn('orders', 'rider_accepted_at')) {
                $table->timestamp('rider_accepted_at')->nullable()->after('assigned_at');
            }
            if (! Schema::hasColumn('orders', 'picked_up_at')) {
                $table->timestamp('picked_up_at')->nullable()->after('rider_accepted_at');
            }
            if (! Schema::hasColumn('orders', 'on_the_way_at')) {
                $table->timestamp('on_the_way_at')->nullable()->after('picked_up_at');
            }
            if (! Schema::hasColumn('orders', 'delivered_at')) {
                $table->timestamp('delivered_at')->nullable()->after('on_the_way_at');
            }
            if (! Schema::hasColumn('orders', 'estimated_delivery_time')) {
                $table->timestamp('estimated_delivery_time')->nullable()->after('delivered_at');
            }
            if (! Schema::hasColumn('orders', 'delivery_notes')) {
                $table->text('delivery_notes')->nullable()->after('estimated_delivery_time');
            }
            if (! Schema::hasColumn('orders', 'special_delivery_notes')) {
                $table->text('special_delivery_notes')->nullable()->after('delivery_notes');
            }
            if (! Schema::hasColumn('orders', 'proof_of_delivery_note')) {
                $table->text('proof_of_delivery_note')->nullable()->after('special_delivery_notes');
            }
            if (! Schema::hasColumn('orders', 'proof_of_delivery_photo_url')) {
                $table->string('proof_of_delivery_photo_url')->nullable()->after('proof_of_delivery_note');
            }
            if (! Schema::hasColumn('orders', 'proof_of_delivery_recipient')) {
                $table->string('proof_of_delivery_recipient')->nullable()->after('proof_of_delivery_photo_url');
            }
            if (! Schema::hasColumn('orders', 'customer_confirmed_delivery_at')) {
                $table->timestamp('customer_confirmed_delivery_at')->nullable()->after('proof_of_delivery_recipient');
            }
            if (! Schema::hasColumn('orders', 'customer_reported_delivery_issue_at')) {
                $table->timestamp('customer_reported_delivery_issue_at')->nullable()->after('customer_confirmed_delivery_at');
            }
            if (! Schema::hasColumn('orders', 'delivery_issue_note')) {
                $table->text('delivery_issue_note')->nullable()->after('customer_reported_delivery_issue_at');
            }
        });

        if (! Schema::hasTable('deliveries')) {
            Schema::create('deliveries', function (Blueprint $table) {
                $table->id();
                $table->foreignId('order_id')->unique()->constrained()->cascadeOnDelete();
                $table->foreignId('rider_id')->nullable()->constrained('users')->nullOnDelete();
                $table->string('status', 30)->default('assigned');
                $table->timestamp('assigned_at')->nullable();
                $table->timestamp('accepted_at')->nullable();
                $table->timestamp('picked_up_at')->nullable();
                $table->timestamp('on_the_way_at')->nullable();
                $table->timestamp('delivered_at')->nullable();
                $table->timestamp('cancelled_at')->nullable();
                $table->timestamp('estimated_delivery_time')->nullable();
                $table->text('delivery_notes')->nullable();
                $table->text('proof_of_delivery_note')->nullable();
                $table->string('proof_of_delivery_photo_url')->nullable();
                $table->string('proof_of_delivery_receiver_name')->nullable();
                $table->timestamps();

                $table->index(['rider_id', 'status']);
                $table->index('assigned_at');
                $table->index('delivered_at');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('deliveries');
    }
};
