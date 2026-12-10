<?php

namespace App\Http\Controllers;

use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * API REST identique pour les trois frameworks :
 * GET /api/products, GET /api/products/{id}, POST /api/products,
 * PUT /api/products/{id}, DELETE /api/products/{id}
 */
class ProductController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(Product::all());
    }

    public function show(int $id): JsonResponse
    {
        $product = Product::find($id);

        return $product
            ? response()->json($product)
            : $this->notFound();
    }

    public function store(Request $request): JsonResponse
    {
        if (! $request->has(['name', 'price'])) {
            return response()->json(['message' => 'name et price sont obligatoires'], 400);
        }

        $product = Product::create($request->only(['name', 'price']));

        return response()->json($product->fresh(), 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $product = Product::find($id);
        if (! $product) {
            return $this->notFound();
        }

        $product->update($request->only(['name', 'price']));

        return response()->json($product->fresh());
    }

    public function destroy(int $id): JsonResponse
    {
        $product = Product::find($id);
        if (! $product) {
            return $this->notFound();
        }

        $product->delete();

        return response()->json(null, 204);
    }

    private function notFound(): JsonResponse
    {
        return response()->json(['message' => 'Produit introuvable'], 404);
    }
}
