<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\SaveAdminSettingsWorkspaceRequest;
use App\Http\Requests\Admin\UpdateOurStoryRequest;
use App\Http\Requests\Admin\UpdateSettingRequest;
use App\Models\Setting;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class SettingController extends Controller
{
    private const DEFAULT_OUR_STORY = [
        'label' => 'ABOUT VALCO CAFE',
        'title' => 'A calm place for coffee and conversation.',
        'description_paragraph_1' => 'Valco Cafe is designed to feel warm, composed, and easy to settle into. The space, food, and coffee are presented with care, without trying to feel overstated.',
        'description_paragraph_2' => 'This section keeps the story simple: a dark coffeehouse setting, a grounded visual identity, and a comfortable atmosphere for everyday visits. The goal is to present the brand clearly and honestly, with room for the space itself to speak.',
        'image_alt_text' => 'Valco Cafe story image',
    ];

    public function show()
    {
        $setting = $this->firstOrCreateSetting();

        return response()->json($setting);
    }

    public function update(UpdateSettingRequest $request)
    {
        $setting = $this->firstOrCreateSetting();
        Log::info('Admin settings update payload received.', $request->validated());

        $setting->fill($request->validated());
        if (($request->validated('notification_sound_source') ?? $setting->notification_sound_source) === 'default') {
            $setting->notification_sound_preset = $request->validated('notification_sound_preset')
                ?? $setting->notification_sound_preset
                ?? 'bell';
        }
        $setting->updated_by = $request->user()?->id;
        $setting->save();

        return response()->json($setting->fresh());
    }

    public function saveWorkspace(SaveAdminSettingsWorkspaceRequest $request)
    {
        $setting = $this->firstOrCreateSetting();
        $validated = $request->validated();

        Log::info('Admin settings workspace payload received.', [
            'payload' => collect($validated)
                ->except(['notification_sound_file', 'our_story_image'])
                ->all(),
            'notification_sound_file' => $request->file('notification_sound_file')?->getClientOriginalName(),
            'our_story_image' => $request->file('our_story_image')?->getClientOriginalName(),
        ]);

        $newOurStoryImagePath = null;
        $newNotificationSoundPath = null;

        DB::beginTransaction();

        try {
            $payload = [
                'cafe_name' => $validated['cafe_name'],
                'logo_url' => $validated['logo_url'] ?? null,
                'contact_phone' => $validated['contact_phone'] ?? null,
                'contact_email' => $validated['contact_email'] ?? null,
                // Preserve the existing location value when the admin form no
                // longer submits the location/delivery fields.
                'address' => $validated['address'] ?? $setting->address,
                // Keep the existing schedule when the admin UI stops sending
                // the payload. This prevents accidental data loss while the
                // field is hidden from the form.
                'business_hours' => $validated['business_hours'] ?? $setting->business_hours,
                // Keep the existing delivery fee when the field is omitted.
                'delivery_fee' => $validated['delivery_fee'] ?? $setting->delivery_fee,
                'notification_sound_source' => $validated['notification_sound_source'] ?? $setting->notification_sound_source ?? 'default',
                'notification_sound_preset' => $validated['notification_sound_preset'] ?? $setting->notification_sound_preset ?? 'bell',
                'notification_sound_url' => $validated['notification_sound_url'] ?? $setting->notification_sound_url,
                'our_story_title' => $validated['our_story_title'],
                'our_story_label' => $validated['our_story_label'],
                'our_story_description_1' => $validated['our_story_description_paragraph_1'],
                'our_story_description_2' => $validated['our_story_description_paragraph_2'],
                'our_story_image_alt_text' => $validated['our_story_image_alt_text'],
                'updated_by' => $request->user()?->id,
            ];

            if ($request->hasFile('our_story_image')) {
                $this->deleteOurStoryImage($setting->our_story_image_path);
                $newOurStoryImagePath = $request->file('our_story_image')->store('our-story', 'public');
                $payload['our_story_image_path'] = Storage::url($newOurStoryImagePath);
            }

            if ($request->hasFile('notification_sound_file')) {
                $file = $request->file('notification_sound_file');

                if (strtolower($file->getClientOriginalExtension()) !== 'mp3') {
                    throw new \RuntimeException('Only MP3 files are allowed.');
                }

                $this->deleteNotificationSound($setting->notification_sound_path);
                $newNotificationSoundPath = $file->storeAs(
                    'settings-sounds',
                    sprintf('barista-sound-%s-%s.mp3', now()->format('YmdHis'), uniqid()),
                    'public',
                );
                $payload['notification_sound_path'] = Storage::url($newNotificationSoundPath);
                $payload['notification_sound_url'] = url(Storage::url($newNotificationSoundPath));
            }

            if (($payload['notification_sound_source'] ?? 'default') === 'default') {
                $payload['notification_sound_preset'] = $validated['notification_sound_preset']
                    ?? $setting->notification_sound_preset
                    ?? 'bell';
            }

            $setting->forceFill($payload)->save();

            DB::commit();

            $freshSetting = $setting->fresh();

            return response()->json([
                'setting' => $freshSetting,
                'our_story' => $this->serializeOurStory($freshSetting),
            ]);
        } catch (\Throwable $exception) {
            DB::rollBack();

            if ($newOurStoryImagePath !== null) {
                Storage::disk('public')->delete($newOurStoryImagePath);
            }

            if ($newNotificationSoundPath !== null) {
                Storage::disk('public')->delete($newNotificationSoundPath);
            }

            throw $exception;
        }
    }

    public function showOurStory()
    {
        return response()->json($this->serializeOurStory($this->firstOrCreateSetting()));
    }

    public function updateOurStory(UpdateOurStoryRequest $request)
    {
        $setting = $this->firstOrCreateSetting();
        $validated = $request->validated();

        $payload = [
            'our_story_title' => $validated['title'] ?? $setting->our_story_title,
            'our_story_label' => $validated['label'] ?? $setting->our_story_label,
            'our_story_description_1' => $validated['description_paragraph_1'] ?? $setting->our_story_description_1,
            'our_story_description_2' => $validated['description_paragraph_2'] ?? $setting->our_story_description_2,
            'our_story_image_alt_text' => $validated['image_alt_text'] ?? $setting->our_story_image_alt_text,
            'updated_by' => $request->user()?->id,
        ];

        if ($request->hasFile('image')) {
            $file = $request->file('image');
            $this->deleteOurStoryImage($setting->our_story_image_path);

            $storedPath = $file->store('our-story', 'public');
            $payload['our_story_image_path'] = Storage::url($storedPath);
        }

        $setting->forceFill($payload)->save();

        return response()->json($this->serializeOurStory($setting->fresh()));
    }

    public function uploadNotificationSound(Request $request)
    {
        $validated = $request->validate([
            'file' => ['required', 'file', 'mimetypes:audio/mpeg,audio/mp3', 'max:2048'],
        ]);

        $setting = $this->firstOrCreateSetting();

        $file = $validated['file'];

        if (strtolower($file->getClientOriginalExtension()) !== 'mp3') {
            return response()->json([
                'message' => 'Only MP3 files are allowed.',
            ], Response::HTTP_UNPROCESSABLE_ENTITY);
        }

        $this->deleteNotificationSound($setting->notification_sound_path);
        $storedPath = $file->storeAs(
            'settings-sounds',
            sprintf('barista-sound-%s-%s.mp3', now()->format('YmdHis'), uniqid()),
            'public',
        );
        $publicPath = Storage::url($storedPath);
        $fileUrl = url($publicPath);

        $setting->forceFill([
            'notification_sound_url' => $fileUrl,
            'notification_sound_path' => $publicPath,
            'updated_by' => $request->user()?->id,
        ])->save();

        return response()->json($setting->fresh(), Response::HTTP_CREATED);
    }

    private function firstOrCreateSetting(): Setting
    {
        return Setting::query()->first() ?? Setting::query()->create([
            'cafe_name' => 'Valco Cafe',
            'address' => config(
                'services.delivery.origin_address',
                'Andres Bonifacio Street, Poblacion, Valencia City, 8709 Bukidnon, Philippines'
            ),
            'delivery_fee' => config('services.delivery.rate_per_km', 20),
            'notification_sound_source' => 'default',
            'notification_sound_preset' => 'bell',
        ]);
    }

    private function serializeOurStory(Setting $setting): array
    {
        return [
            'title' => $setting->our_story_title ?: self::DEFAULT_OUR_STORY['title'],
            'label' => $setting->our_story_label ?: self::DEFAULT_OUR_STORY['label'],
            'description_paragraph_1' => $setting->our_story_description_1 ?: self::DEFAULT_OUR_STORY['description_paragraph_1'],
            'description_paragraph_2' => $setting->our_story_description_2 ?: self::DEFAULT_OUR_STORY['description_paragraph_2'],
            'image_path' => $setting->our_story_image_path,
            'image_url' => $this->ourStoryImageUrl($setting->our_story_image_path),
            'image_alt_text' => $setting->our_story_image_alt_text ?: self::DEFAULT_OUR_STORY['image_alt_text'],
            'uses_default_image' => empty($setting->our_story_image_path),
        ];
    }

    private function ourStoryImageUrl(?string $path): ?string
    {
        if (empty($path)) {
            return null;
        }

        if (preg_match('/^https?:\/\//i', $path) === 1) {
            return $path;
        }

        return url($path);
    }

    private function deleteOurStoryImage(?string $storedValue): void
    {
        if (empty($storedValue)) {
            return;
        }

        $diskPath = $this->publicDiskPathFromStoredValue($storedValue);
        if ($diskPath !== null) {
            Storage::disk('public')->delete($diskPath);
            return;
        }

        $legacyPath = ltrim(parse_url($storedValue, PHP_URL_PATH) ?: $storedValue, '/');
        if ($legacyPath !== '' && str_starts_with($legacyPath, 'uploads/settings-our-story/')) {
            $absoluteLegacyPath = public_path($legacyPath);
            if (File::exists($absoluteLegacyPath)) {
                File::delete($absoluteLegacyPath);
            }
        }
    }

    private function publicDiskPathFromStoredValue(?string $storedValue): ?string
    {
        if (empty($storedValue)) {
            return null;
        }

        $path = parse_url($storedValue, PHP_URL_PATH) ?: $storedValue;
        $normalizedPath = trim($path);

        if (str_starts_with($normalizedPath, '/storage/')) {
            return substr($normalizedPath, strlen('/storage/'));
        }

        if (str_starts_with($normalizedPath, 'storage/')) {
            return substr($normalizedPath, strlen('storage/'));
        }

        return null;
    }

    private function deleteNotificationSound(?string $storedValue): void
    {
        if (empty($storedValue)) {
            return;
        }

        $diskPath = $this->publicDiskPathFromStoredValue($storedValue);
        if ($diskPath !== null) {
            Storage::disk('public')->delete($diskPath);
            return;
        }

        $legacyPath = ltrim(parse_url($storedValue, PHP_URL_PATH) ?: $storedValue, '/');
        if ($legacyPath !== '' && str_starts_with($legacyPath, 'uploads/settings-sounds/')) {
            $absoluteLegacyPath = public_path($legacyPath);
            if (File::exists($absoluteLegacyPath)) {
                File::delete($absoluteLegacyPath);
            }
        }
    }
}
