<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\MenuItem;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $roles = [
            'admin' => Role::firstOrCreate(['slug' => 'admin'], ['name' => 'Admin']),
            'cashier' => Role::firstOrCreate(['slug' => 'cashier'], ['name' => 'Cashier']),
            'barista' => Role::firstOrCreate(['slug' => 'barista'], ['name' => 'Barista']),
            'delivery_rider' => Role::firstOrCreate(['slug' => 'delivery_rider'], ['name' => 'Delivery Rider']),
            'customer' => Role::firstOrCreate(['slug' => 'customer'], ['name' => 'Customer']),
        ];

        User::updateOrCreate(
            ['email' => 'admin@valcocafe.test'],
            [
                'name' => 'Valco Admin',
                'role_id' => $roles['admin']->id,
                'phone' => '09170000001',
                'is_active' => true,
                'password' => Hash::make('password123'),
            ]
        );

        User::updateOrCreate(
            ['email' => 'cashier@valcocafe.test'],
            [
                'name' => 'Valco Cashier',
                'role_id' => $roles['cashier']->id,
                'phone' => '09170000002',
                'is_active' => true,
                'password' => Hash::make('password123'),
            ]
        );

        User::updateOrCreate(
            ['email' => 'barista@valcocafe.test'],
            [
                'name' => 'Valco Barista',
                'role_id' => $roles['barista']->id,
                'phone' => '09170000003',
                'is_active' => true,
                'password' => Hash::make('password123'),
            ]
        );

        User::updateOrCreate(
            ['email' => 'customer@valcocafe.test'],
            [
                'name' => 'Valco Customer',
                'role_id' => $roles['customer']->id,
                'phone' => '09170000004',
                'is_active' => true,
                'password' => Hash::make('password123'),
            ]
        );

        User::updateOrCreate(
            ['email' => 'delivery@valcocafe.test'],
            [
                'name' => 'Valco Delivery Rider',
                'role_id' => $roles['delivery_rider']->id,
                'phone' => '09170000005',
                'is_active' => true,
                'password' => Hash::make('12345'),
            ]
        );

        $categoryRecords = [
            [
                'slug' => 'coffee',
                'name' => 'Coffee',
                'description' => 'Espresso-based and brewed coffee drinks.',
                'sort_order' => 1,
            ],
            [
                'slug' => 'non-coffee',
                'name' => 'Non-Coffee',
                'description' => 'Chocolate, milk-based, and other non-coffee beverages.',
                'sort_order' => 2,
            ],
            [
                'slug' => 'tea',
                'name' => 'Tea',
                'description' => 'Tea-based drinks served hot or iced.',
                'sort_order' => 3,
            ],
            [
                'slug' => 'frappe',
                'name' => 'Frappe',
                'description' => 'Blended iced drinks and frappe selections.',
                'sort_order' => 4,
            ],
            [
                'slug' => 'snacks',
                'name' => 'Snacks',
                'description' => 'Light bites and quick cafe snacks.',
                'sort_order' => 5,
            ],
            [
                'slug' => 'meals',
                'name' => 'Meals',
                'description' => 'Cafe meals for dine-in, pickup, or delivery.',
                'sort_order' => 6,
            ],
            [
                'slug' => 'desserts',
                'name' => 'Desserts',
                'description' => 'Sweet cakes, pastries, and dessert items.',
                'sort_order' => 7,
            ],
        ];

        $categories = [];

        foreach ($categoryRecords as $categoryRecord) {
            $categories[$categoryRecord['slug']] = Category::updateOrCreate(
                ['slug' => $categoryRecord['slug']],
                [
                    'name' => $categoryRecord['name'],
                    'description' => $categoryRecord['description'],
                    'sort_order' => $categoryRecord['sort_order'],
                    'is_active' => true,
                ]
            );
        }

        MenuItem::firstOrCreate(
            ['name' => 'Americano'],
            [
                'category_id' => $categories['coffee']->id,
                'description' => 'Espresso with hot water',
                'price' => 120,
                'is_available' => true,
                'is_active' => true,
            ]
        );
        MenuItem::firstOrCreate(
            ['name' => 'Cappuccino'],
            [
                'category_id' => $categories['coffee']->id,
                'description' => 'Espresso with steamed milk foam',
                'price' => 145,
                'is_available' => true,
                'is_active' => true,
            ]
        );
        MenuItem::firstOrCreate(
            ['name' => 'Matcha Latte'],
            [
                'category_id' => $categories['tea']->id,
                'description' => 'Creamy matcha latte',
                'price' => 160,
                'is_available' => true,
                'is_active' => true,
            ]
        );

        DB::table('settings')->updateOrInsert(
            ['id' => 1],
            [
                'cafe_name' => 'Valco Cafe',
                'contact_phone' => '09170000001',
                'contact_email' => 'hello@valcocafe.test',
                'address' => config(
                    'services.delivery.origin_address',
                    'Andres Bonifacio Street, Poblacion, Valencia City, 8709 Bukidnon, Philippines'
                ),
                'business_hours' => json_encode([
                    'monday' => ['open' => '08:00', 'close' => '21:00'],
                    'tuesday' => ['open' => '08:00', 'close' => '21:00'],
                    'wednesday' => ['open' => '08:00', 'close' => '21:00'],
                    'thursday' => ['open' => '08:00', 'close' => '21:00'],
                    'friday' => ['open' => '08:00', 'close' => '22:00'],
                    'saturday' => ['open' => '08:00', 'close' => '22:00'],
                    'sunday' => ['open' => '09:00', 'close' => '20:00'],
                ]),
                'delivery_fee' => config('services.delivery.rate_per_km', 20),
                'notification_sound_source' => 'default',
                'notification_sound_preset' => 'bell',
                'created_at' => now(),
                'updated_at' => now(),
            ]
        );
    }
}
