<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OurStorySettingsTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_get_returns_default_our_story_content_when_no_custom_content_exists(): void
    {
        $this->getJson('/api/settings/our-story')
            ->assertOk()
            ->assertJsonPath('label', 'ABOUT VALCO CAFE')
            ->assertJsonPath('title', 'A calm place for coffee and conversation.')
            ->assertJsonPath('uses_default_image', true)
            ->assertJsonPath('image_url', null);
    }

    public function test_admin_can_update_and_retrieve_custom_our_story_content(): void
    {
        Storage::fake('public');

        $admin = $this->createUserWithRole('admin');
        Sanctum::actingAs($admin);

        $file = UploadedFile::fake()->image('our-story.webp', 1200, 900);

        $response = $this->post('/api/settings/our-story', [
            '_method' => 'PUT',
            'title' => 'Our newest chapter',
            'label' => 'OUR STORY',
            'description_paragraph_1' => 'Paragraph one.',
            'description_paragraph_2' => 'Paragraph two.',
            'image_alt_text' => 'Cafe interior photo',
            'image' => $file,
        ])->assertOk()
            ->assertJsonPath('title', 'Our newest chapter')
            ->assertJsonPath('label', 'OUR STORY')
            ->assertJsonPath('description_paragraph_1', 'Paragraph one.')
            ->assertJsonPath('description_paragraph_2', 'Paragraph two.')
            ->assertJsonPath('image_alt_text', 'Cafe interior photo')
            ->assertJsonPath('uses_default_image', false);

        $this->assertIsString($response->json('image_path'));
        $this->assertIsString($response->json('image_url'));
        $this->assertStringStartsWith('/storage/our-story/', $response->json('image_path'));
        $this->assertStringContainsString('/storage/our-story/', $response->json('image_url'));

        $storedPath = ltrim(
            str_replace('/storage/', '', $response->json('image_path')),
            '/',
        );

        Storage::disk('public')->assertExists($storedPath);

        $this->getJson('/api/settings/our-story')
            ->assertOk()
            ->assertJsonPath('title', 'Our newest chapter')
            ->assertJsonPath('label', 'OUR STORY')
            ->assertJsonPath('description_paragraph_1', 'Paragraph one.')
            ->assertJsonPath('description_paragraph_2', 'Paragraph two.')
            ->assertJsonPath('image_alt_text', 'Cafe interior photo')
            ->assertJsonPath('image_path', $response->json('image_path'))
            ->assertJsonPath('image_url', $response->json('image_url'));
    }

    public function test_admin_workspace_save_persists_settings_and_files(): void
    {
        Storage::fake('public');

        $admin = $this->createUserWithRole('admin');
        Sanctum::actingAs($admin);

        $storyImage = UploadedFile::fake()->image('story.png', 1200, 900);
        $soundFile = UploadedFile::fake()->create(
            'barista.mp3',
            256,
            'audio/mpeg',
        );

        $response = $this->post('/api/admin/settings/workspace', [
            'cafe_name' => 'Valco Cafe Prime',
            'contact_phone' => '09171234567',
            'contact_email' => 'admin@valco.test',
            'address' => 'Valencia City, Bukidnon',
            'business_hours' => json_encode([
                'monday' => '08:00-18:00',
                'tuesday' => '08:00-18:00',
            ]),
            'delivery_fee' => '59.50',
            'notification_sound_source' => 'custom',
            'notification_sound_preset' => 'chime',
            'our_story_title' => 'Fresh coffee, saved properly.',
            'our_story_label' => 'OUR STORY',
            'our_story_description_paragraph_1' => 'Paragraph one saved.',
            'our_story_description_paragraph_2' => 'Paragraph two saved.',
            'our_story_image_alt_text' => 'New story image',
            'our_story_image' => $storyImage,
            'notification_sound_file' => $soundFile,
        ]);

        $response->assertOk()
            ->assertJsonPath('setting.cafe_name', 'Valco Cafe Prime')
            ->assertJsonPath('setting.contact_phone', '09171234567')
            ->assertJsonPath('setting.contact_email', 'admin@valco.test')
            ->assertJsonPath('setting.address', 'Valencia City, Bukidnon')
            ->assertJsonPath('setting.delivery_fee', '59.50')
            ->assertJsonPath('setting.notification_sound_source', 'custom')
            ->assertJsonPath('setting.notification_sound_preset', 'chime')
            ->assertJsonPath('our_story.title', 'Fresh coffee, saved properly.')
            ->assertJsonPath('our_story.image_alt_text', 'New story image');

        $storyPath = ltrim(
            str_replace('/storage/', '', $response->json('our_story.image_path')),
            '/',
        );
        $soundPath = ltrim(
            str_replace('/storage/', '', $response->json('setting.notification_sound_path')),
            '/',
        );

        Storage::disk('public')->assertExists($storyPath);
        Storage::disk('public')->assertExists($soundPath);

        $this->getJson('/api/admin/settings')
            ->assertOk()
            ->assertJsonPath('cafe_name', 'Valco Cafe Prime')
            ->assertJsonPath('contact_phone', '09171234567')
            ->assertJsonPath('contact_email', 'admin@valco.test')
            ->assertJsonPath('delivery_fee', '59.50')
            ->assertJsonPath('notification_sound_source', 'custom')
            ->assertJsonPath('notification_sound_preset', 'chime');

        $this->getJson('/api/settings/our-story')
            ->assertOk()
            ->assertJsonPath('title', 'Fresh coffee, saved properly.')
            ->assertJsonPath('description_paragraph_1', 'Paragraph one saved.')
            ->assertJsonPath('description_paragraph_2', 'Paragraph two saved.')
            ->assertJsonPath('image_alt_text', 'New story image');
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
