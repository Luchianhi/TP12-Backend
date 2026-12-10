<?php

use App\Http\Controllers\ProductController;
use Illuminate\Support\Facades\Route;

// Préfixe /api ajouté automatiquement (bootstrap/app.php)
// => /api/products, /api/products/{id}
Route::apiResource('products', ProductController::class)
    ->parameters(['products' => 'id']);
