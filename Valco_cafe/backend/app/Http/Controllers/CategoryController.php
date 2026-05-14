<?php

namespace App\Http\Controllers;

use App\Models\Category;

class CategoryController extends Controller
{
    public function index()
    {
        return response()->json(
            Category::query()->where('is_active', true)->orderBy('name')->get()
        );
    }
}
