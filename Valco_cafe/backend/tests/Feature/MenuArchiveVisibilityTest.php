<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\MenuItem;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class MenuArchiveVisibilityTest extends TestCase
{
    use RefreshDatabase;

    public function test_archived_menu_items_are_hidden_from_public_menu(): void
    {
        $category = Category::query()->create([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
        ]);

        MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Visible Latte',
            'description' => 'Visible item',
            'price' => 150,
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Archived Latte',
            'description' => 'Archived item',
            'price' => 160,
            'is_available' => true,
            'is_active' => false,
            'archived_at' => now(),
        ]);

        $this->getJson('/api/menu')
            ->assertOk()
            ->assertJsonCount(1)
            ->assertJsonPath('0.name', 'Visible Latte');
    }

    public function test_restoring_archived_menu_item_clears_archived_at(): void
    {
        $admin = $this->createUserWithRole('admin');
        $category = Category::query()->create([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
        ]);

        $menuItem = MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Restorable Latte',
            'description' => 'Archived item',
            'price' => 170,
            'is_available' => true,
            'is_active' => false,
            'archived_at' => now(),
        ]);

        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/archive/menu/{$menuItem->id}/restore")
            ->assertOk();

        $this->assertDatabaseHas('menu_items', [
            'id' => $menuItem->id,
            'is_active' => true,
            'archived_at' => null,
        ]);

        $this->getJson('/api/menu')
            ->assertOk()
            ->assertJsonFragment([
                'name' => 'Restorable Latte',
            ]);
    }

    public function test_public_menu_returns_image_url_for_visible_items(): void
    {
        $category = Category::query()->create([
            'name' => 'Coffee',
            'slug' => 'coffee',
            'description' => 'Coffee drinks',
            'sort_order' => 1,
            'is_active' => true,
        ]);

        MenuItem::query()->create([
            'category_id' => $category->id,
            'name' => 'Photo Latte',
            'description' => 'Visible item with photo',
            'price' => 180,
            'image_path' => 'menu-images/photo-latte.jpg',
            'is_available' => true,
            'is_active' => true,
            'archived_at' => null,
        ]);

        $this->getJson('/api/menu')
            ->assertOk()
            ->assertJsonPath('0.name', 'Photo Latte')
            ->assertJsonPath(
                '0.image_url',
                asset('storage/menu-images/photo-latte.jpg')
            );
    }

    private function createUserWithRole(string $slug): User
    {
        $role = Role::query()->create([
            'name' => ucfirst(str_replace('_', ' ', $slug)),
            'slug' => $slug,
        ]);

        return User::factory()->create([
            'role_id' => $role->id,
            'is_active' => true,
        ]);
    }
}
