// MySQL connection pool for Amazon RDS for MySQL.
// Connection settings come from environment variables (see .env.example).
const mysql = require('mysql2/promise');

function createPool() {
  return mysql.createPool({
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'equipment_loans',
    waitForConnections: true,
    connectionLimit: 10,
    connectTimeout: 10000,
    dateStrings: true, // return DATE/DATETIME as strings, not JS Date objects
  });
}

module.exports = { createPool };
