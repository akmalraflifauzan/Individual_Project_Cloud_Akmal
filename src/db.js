// MySQL connection pool for Amazon RDS for MySQL.
// Pass a config object from src/config.js; without one, environment variables are used
// (this keeps the integration tests and local runs working).
const mysql = require('mysql2/promise');

function createPool(config = {}) {
  return mysql.createPool({
    host: config.host ?? process.env.DB_HOST,
    port: Number(config.port ?? process.env.DB_PORT ?? 3306),
    user: config.user ?? process.env.DB_USER,
    password: config.password ?? process.env.DB_PASSWORD,
    database: config.database ?? process.env.DB_NAME ?? 'equipment_loans',
    waitForConnections: true,
    connectionLimit: 10,
    connectTimeout: 10000,
    dateStrings: true, // return DATE/DATETIME as strings, not JS Date objects
  });
}

module.exports = { createPool };
