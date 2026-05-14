<?php

namespace App\Http\Controllers;

use App\Models\GalleryItem;

class GalleryController extends Controller {
    public function index() {
        return response()->json(
            GalleryItem::where('is_visible', true)
                ->orderBy('sort_order')
                ->orderByDesc('created_at')
                ->get()
        );
    }
}
