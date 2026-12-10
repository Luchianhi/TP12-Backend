// LAB12 - API produits Express.js
// Mêmes routes que Spring Boot et Laravel :
// GET /api/products, GET /api/products/:id, POST /api/products,
// PUT /api/products/:id, DELETE /api/products/:id
const express = require('express');
const mysql = require('mysql2/promise');

const PORT = Number(process.env.PORT || 3000);

// Variables fournies par docker-compose.yml (DB_HOST, DB_USER, DB_PASSWORD, DB_NAME)
const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || 'root',
  database: process.env.DB_NAME || 'products_db',
  waitForConnections: true,
  connectionLimit: 10, // même taille de pool que Spring Boot (équité)
  queueLimit: 0,
  decimalNumbers: true, // DECIMAL renvoyé en nombre (10.99) et non en chaîne
});

const app = express();
app.use(express.json());

const notFound = (res) => res.status(404).json({ message: 'Produit introuvable' });

// GET /api/products
app.get('/api/products', async (req, res, next) => {
  try {
    const [rows] = await pool.query('SELECT id, name, price, created_at FROM products');
    res.json(rows);
  } catch (err) {
    next(err);
  }
});

// GET /api/products/:id
app.get('/api/products/:id', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, name, price, created_at FROM products WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) return notFound(res);
    res.json(rows[0]);
  } catch (err) {
    next(err);
  }
});

// POST /api/products
app.post('/api/products', async (req, res, next) => {
  try {
    const { name, price } = req.body || {};
    if (name === undefined || price === undefined) {
      return res.status(400).json({ message: 'name et price sont obligatoires' });
    }
    const [result] = await pool.query('INSERT INTO products (name, price) VALUES (?, ?)', [name, price]);
    const [rows] = await pool.query(
      'SELECT id, name, price, created_at FROM products WHERE id = ?',
      [result.insertId]
    );
    res.status(201).json(rows[0]);
  } catch (err) {
    next(err);
  }
});

// PUT /api/products/:id
app.put('/api/products/:id', async (req, res, next) => {
  try {
    const [found] = await pool.query('SELECT id, name, price FROM products WHERE id = ?', [req.params.id]);
    if (found.length === 0) return notFound(res);

    const name = req.body?.name ?? found[0].name;
    const price = req.body?.price ?? found[0].price;
    await pool.query('UPDATE products SET name = ?, price = ? WHERE id = ?', [name, price, req.params.id]);

    const [rows] = await pool.query(
      'SELECT id, name, price, created_at FROM products WHERE id = ?',
      [req.params.id]
    );
    res.json(rows[0]);
  } catch (err) {
    next(err);
  }
});

// DELETE /api/products/:id
app.delete('/api/products/:id', async (req, res, next) => {
  try {
    const [result] = await pool.query('DELETE FROM products WHERE id = ?', [req.params.id]);
    if (result.affectedRows === 0) return notFound(res);
    res.status(204).end();
  } catch (err) {
    next(err);
  }
});

// Gestion centralisée des erreurs (visible via `docker logs express_app`)
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ message: 'Erreur serveur', error: err.code || err.message });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Express API en écoute sur http://localhost:${PORT}/api/products`);
});
