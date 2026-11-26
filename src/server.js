// Entry point: loads .env, creates the RDS connection pool, starts the HTTP server.
require('dotenv').config();
const { createPool } = require('./db');
const { createApp } = require('./app');

const PORT = Number(process.env.PORT || 3000);
const pool = createPool();
const app = createApp(pool);

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Equipment Loan API listening on port ${PORT} (DB host: ${process.env.DB_HOST})`);
});
