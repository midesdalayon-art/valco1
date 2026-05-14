<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\GalleryItem;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class GalleryController extends Controller
{
    public function index()
    {
        return response()->json(
            GalleryItem::query()
                ->orderBy('sort_order')
                ->orderByDesc('created_at')
                ->get()
        );
    }

    public function store(Request $request)
    {
        $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'caption' => ['nullable', 'string', 'max:500'],
            'image' => ['required', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'sort_order' => ['nullable', 'integer'],
            'is_visible' => ['nullable', 'boolean'],
        ]);

        $path = $request->file('image')->store('gallery', 'public');

        $item = GalleryItem::create([
            'title' => $request->input('title'),
            'caption' => $request->input('caption'),
            'image_path' => $path,
            'sort_order' => $request->input('sort_order', 0),
            'is_visible' => $request->boolean('is_visible', true),
        ]);

        return response()->json($item, 201);
    }

    public function update(Request $request, GalleryItem $gallery)
    {
        $request->validate([
            'title'      => ['sometimes', 'string', 'max:255'],
            'caption'    => ['nullable', 'string', 'max:500'],
            'image'      => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'sort_order' => ['nullable', 'integer'],
            'is_visible' => ['nullable'],
        ]);

        if ($request->has('title')) {
            $gallery->title = $request->input('title');
        }
        if ($request->has('caption')) {
            $gallery->caption = $request->input('caption');
        }
        if ($request->has('sort_order')) {
            $gallery->sort_order = (int) $request->input('sort_order');
        }
        if ($request->has('is_visible')) {
            $gallery->is_visible = filter_var(
                $request->input('is_visible'),
                FILTER_VALIDATE_BOOLEAN
            );
        }
        if ($request->hasFile('image')) {
            Storage::disk('public')->delete($gallery->image_path);
            $gallery->image_path = $request->file('image')
                ->store('gallery', 'public');
        }

        $gallery->save();

        return response()->json($gallery->fresh());
    }

    public function destroy(GalleryItem $gallery)
    {
        Storage::disk('public')->delete($gallery->image_path);
        $gallery->delete();

        return response()->json(null, 204);
    }
}