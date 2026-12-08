// Entry point: loads settings (from .env or AWS Secrets Manager), creates the
// RDS connection pool, and starts the HTTP server.
require('dotenv').config();
const { createPool } = require('./db');
const { createApp } = require('./app');
const { loadDbConfig, loadInstanceInfo } = require('./config');

const PORT = Number(process.env.PORT || 3000);

async function main() {
  const dbConfig = await loadDbConfig();
  const instance = await loadInstanceInfo();
  const pool = createPool(dbConfig);
  const app = createApp(pool, instance);

  app.listen(PORT, '0.0.0.0', () => {
    console.log(
      `Equipment Loan API on port ${PORT} | DB host: ${dbConfig.host} | credentials from: ${dbConfig.source}`
      + ` | instance: ${instance.instanceId} (${instance.availabilityZone})`,
    );
  });
}

main().catch((err) => {
  // systemd restarts the service after a failure (Restart=always)
  console.error('Startup failed:', err.message);
  process.exit(1);
});
