<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Table "products" créée par init.sql (étape 4) : id, name, price, created_at.
 */
class Product extends Model
{
    protected $table = 'products';

    // La table n'a pas de colonne updated_at
    const UPDATED_AT = null;

    protected $fillable = ['name', 'price'];

    protected $casts = [
        'price' => 'float',
    ];
}
