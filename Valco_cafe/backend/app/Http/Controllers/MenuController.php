<?php

namespace App\Http\Controllers;

use App\Models\MenuItem;
use Symfony\Component\HttpFoundation\Response;

class MenuController extends Controller
{
    public function index()
    {
        $menu = MenuItem::query()
            ->with('category:id,name,slug')
            ->publiclyVisible()
            ->orderBy('name')
            ->get();

        return response()->json($menu);
    }

    public function show(MenuItem $menu)
    {
        $menu->load('category:id,name,slug');

        if (! $menu->is_active || ! $menu->is_available) {
            return response()->json([
                'message' => 'Product not found.',
            ], Response::HTTP_NOT_FOUND);
        }

        if (MenuItem::usesArchivedAtColumn() && $menu->archived_at !== null) {
            return response()->json([
                'message' => 'Product not found.',
            ], Response::HTTP_NOT_FOUND);
        }

        return response()->json($menu);
    }
}
