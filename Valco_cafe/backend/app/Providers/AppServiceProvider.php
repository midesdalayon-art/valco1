<?php

namespace App\Providers;

use App\Models\Order;
use App\Models\OrderItem;
use App\Policies\BaristaPolicy;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Gate::policy(Order::class, BaristaPolicy::class);
        Gate::policy(OrderItem::class, BaristaPolicy::class);
    }
}
