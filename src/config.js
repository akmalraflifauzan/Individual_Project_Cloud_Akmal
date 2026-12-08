// Loads database settings and instance metadata at startup.
//
// Database credentials:
//   - If DB_SECRET_ID is set, the username/password (and optionally host/dbname)
//     are read from AWS Secrets Manager using the EC2 instance role.
//     No password is stored on disk or in Git.
//   - Otherwise the values come from environment variables (.env), which is
//     how the app runs locally.
//
// Instance metadata (instance ID and Availability Zone) is read from the EC2
// metadata service (IMDSv2) so /health shows which instance behind the load
// balancer answered the request. Outside EC2 it falls back to "local".

async function loadDbSecret(secretId, region) {
  const { SecretsManagerClient, GetSecretValueCommand } = require('@aws-sdk/client-secrets-manager');
  const client = new SecretsManagerClient({ region });
  const out = await client.send(new GetSecretValueCommand({ SecretId: secretId }));
  return JSON.parse(out.SecretString);
}

async function loadDbConfig() {
  const config = {
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'equipment_loans',
    source: 'environment',
  };

  if (process.env.DB_SECRET_ID) {
    const region = process.env.AWS_REGION || 'us-east-1';
    const secret = await loadDbSecret(process.env.DB_SECRET_ID, region);
    config.user = secret.username;
    config.password = secret.password;
    if (secret.host) config.host = secret.host;
    if (secret.port) config.port = Number(secret.port);
    if (secret.dbname) config.database = secret.dbname;
    config.source = 'secrets-manager';
  }
  return config;
}

async function imds(path, token) {
  const res = await fetch(`http://169.254.169.254/latest/${path}`, {
    headers: { 'X-aws-ec2-metadata-token': token },
    signal: AbortSignal.timeout(1000),
  });
  return res.ok ? res.text() : null;
}

async function loadInstanceInfo() {
  try {
    const tokenRes = await fetch('http://169.254.169.254/latest/api/token', {
      method: 'PUT',
      headers: { 'X-aws-ec2-metadata-token-ttl-seconds': '300' },
      signal: AbortSignal.timeout(1000),
    });
    const token = await tokenRes.text();
    return {
      instanceId: (await imds('meta-data/instance-id', token)) || 'local',
      availabilityZone: (await imds('meta-data/placement/availability-zone', token)) || 'local',
    };
  } catch {
    return { instanceId: 'local', availabilityZone: 'local' };
  }
}

module.exports = { loadDbConfig, loadInstanceInfo };
