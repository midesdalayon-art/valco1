<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\StoreMenuItemRequest;
use App\Http\Requests\Admin\UpdateMenuItemRequest;
use App\Models\ArchiveRecord;
use App\Models\MenuItem;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;

class MenuController extends Controller
{
    public function index()
    {
        return response()->json([
            'menu_items' => MenuItem::query()
                ->with('category:id,name,slug')
                ->notArchived()
                ->orderByDesc('is_active')
                ->orderBy('name')
                ->get(),
        ]);
    }

    public function store(StoreMenuItemRequest $request)
    {
        $validated = $request->validated();

        if ($request->hasFile('image')) {
            $validated['image_path'] = $request->file('image')->store('menu-images', 'public');
        } else {
            $validated['image_path'] = null;
        }

        unset($validated['image']);

        $validated['is_available'] = $validated['is_available'] ?? true;
        $validated['is_active'] = $validated['is_active'] ?? true;

        if (MenuItem::usesArchivedAtColumn()) {
            $validated['archived_at'] = null;
        }

        $menuItem = MenuItem::create($validated);

        return response()->json($menuItem->load('category'), 201);
    }

    public function update(UpdateMenuItemRequest $request, MenuItem $menu)
    {
        $validated = $request->validated();

        if ($request->hasFile('image')) {
            if ($menu->image_path) {
                Storage::disk('public')->delete($menu->image_path);
            }

            $validated['image_path'] = $request->file('image')->store('menu-images', 'public');
        }

        unset($validated['image']);

        $menu->update($validated);

        return response()->json($menu->fresh()->load('category'));
    }

    public function updateAvailability(MenuItem $menu)
    {
        $validated = request()->validate([
            'is_available' => ['required', 'boolean'],
        ]);

        $menu->update([
            'is_available' => $validated['is_available'],
        ]);

        return response()->json($menu->fresh()->load('category'));
    }

    public function updateVisibility(MenuItem $menu)
    {
        $validated = request()->validate([
            'is_active' => ['required', 'boolean'],
        ]);

        $menu->update([
            'is_active' => $validated['is_active'],
            ...(
                MenuItem::usesArchivedAtColumn()
                    ? ['archived_at' => $validated['is_active'] ? null : ($menu->archived_at ?? now())]
                    : []
            ),
        ]);

        if (! Schema::hasTable('archive_records')) {
            return response()->json($menu->fresh()->load('category'));
        }

        if ($validated['is_active']) {
            ArchiveRecord::query()
                ->where('record_type', 'menu_item')
                ->where('record_id', $menu->id)
                ->update([
                    'is_restored' => true,
                    'restored_by' => request()->user()?->id,
                    'restored_at' => now(),
                ]);
        } else {
            ArchiveRecord::query()->updateOrCreate(
                [
                    'record_type' => 'menu_item',
                    'record_id' => $menu->id,
                ],
                [
                    'title' => $menu->name,
                    'archived_data' => [
                        'item_name' => $menu->name,
                        'category' => $menu->category?->name ?? 'Uncategorized',
                        'price' => (float) $menu->price,
                        'availability_before_archive' => (bool) $menu->is_available,
                        'image_url' => $menu->image_url,
                        'description' => $menu->description,
                    ],
                    'archived_by' => request()->user()?->id,
                    'archived_at' => $menu->archived_at ?? now(),
                    'reason' => 'Menu item was removed from the active menu and kept for safe restoration.',
                    'is_restored' => false,
                    'restored_by' => null,
                    'restored_at' => null,
                ]
            );
        }

        return response()->json($menu->fresh()->load('category'));
    }

    public function destroy(MenuItem $menu)
    {
        $menu->update([
            'is_active' => false,
            ...(MenuItem::usesArchivedAtColumn()
                ? ['archived_at' => $menu->archived_at ?? now()]
                : []),
        ]);

        if (! Schema::hasTable('archive_records')) {
            return response()->json([
                'message' => 'Menu item archived successfully.',
            ]);
        }

        ArchiveRecord::query()->updateOrCreate(
            [
                'record_type' => 'menu_item',
                'record_id' => $menu->id,
            ],
            [
                'title' => $menu->name,
                'archived_data' => [
                    'item_name' => $menu->name,
                    'category' => $menu->category?->name ?? 'Uncategorized',
                    'price' => (float) $menu->price,
                    'availability_before_archive' => (bool) $menu->is_available,
                    'image_url' => $menu->image_url,
                    'description' => $menu->description,
                ],
                'archived_by' => request()->user()?->id,
                'archived_at' => $menu->archived_at ?? now(),
                'reason' => 'Menu item was archived instead of permanently deleted.',
                'is_restored' => false,
                'restored_by' => null,
                'restored_at' => null,
            ]
        );

        return response()->json([
            'message' => 'Menu item archived successfully.',
        ]);
    }
}
