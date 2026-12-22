const express = require('express');
const mysql = require('mysql2/promise');
const { createClient } = require('redis');

const app = express();
const PORT = process.env.PORT || 80;

// Database connection pool (credentials fetched at boot from Secrets Manager)
const dbPool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: 'cloudshop'
});

// Redis cache connection (lazy loading pattern)
const redisClient = createClient({
  url: `redis://${process.env.REDIS_HOST}:6379`
});
redisClient.on('error', (err) => console.error('Redis error:', err));
redisClient.connect();

// Health check endpoint for ALB target group
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy', region: process.env.AWS_REGION || 'ap-southeast-2' });
});

// Products endpoint with Redis lazy-loading cache (5-minute TTL)
app.get('/api/products', async (req, res) => {
  try {
    const cached = await redisClient.get('products');
    if (cached) {
      return res.json({ source: 'cache', data: JSON.parse(cached) });
    }
    const [rows] = await dbPool.query('SELECT * FROM products');
    await redisClient.set('products', JSON.stringify(rows), { EX: 300 });
    res.json({ source: 'db', data: rows });
  } catch (err) {
    console.error('Error fetching products:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.listen(PORT, () => console.log(`CloudShop running on port ${PORT}`));
