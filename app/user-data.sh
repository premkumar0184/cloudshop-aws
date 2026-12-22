#!/bin/bash
set -euo pipefail

# Replace placeholders or pass via Launch Template / CloudFormation
EFS_ID="<YOUR_EFS_ID>"
REDIS_ENDPOINT="<YOUR_REDIS_ENDPOINT>"
SECRET_ID="CloudShop/DB/Credentials"
AWS_REGION="${AWS_REGION:-ap-southeast-2}"

# Update system packages and install runtime dependencies
dnf update -y
dnf install -y nodejs amazon-cloudwatch-agent amazon-efs-utils

# Mount shared EFS filesystem
mkdir -p /mnt/efs
mount -t efs "${EFS_ID}:/" /mnt/efs
echo "${EFS_ID}:/ /mnt/efs efs defaults,_netdev 0 0" >> /etc/fstab

# Set up application directory
mkdir -p /opt/cloudshop
cd /opt/cloudshop

cat > package.json << 'EOF'
{
  "name": "cloudshop-app",
  "version": "1.0.0",
  "dependencies": {
    "express": "^4.18.0",
    "mysql2": "^3.6.0",
    "redis": "^4.6.0"
  }
}
EOF

npm install

cat > app.js << 'EOF'
const express = require('express');
const mysql = require('mysql2/promise');
const { createClient } = require('redis');

const app = express();
const PORT = 80;

const dbPool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: 'cloudshop'
});

const redisClient = createClient({
  url: `redis://${process.env.REDIS_HOST}:6379`
});
redisClient.on('error', (err) => console.error('Redis error:', err));
redisClient.connect();

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy', region: process.env.AWS_REGION || 'ap-southeast-2' });
});

app.get('/api/products', async (req, res) => {
  try {
    const cached = await redisClient.get('products');
    if (cached) return res.json(JSON.parse(cached));
    const [rows] = await dbPool.query('SELECT * FROM products');
    await redisClient.set('products', JSON.stringify(rows), { EX: 300 });
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.listen(PORT, () => console.log(`CloudShop running on port ${PORT}`));
EOF

# Fetch database credentials from Secrets Manager at runtime (no hardcoded secrets)
SECRET_JSON=$(aws secretsmanager get-secret-value \
  --secret-id "${SECRET_ID}" \
  --region "${AWS_REGION}" \
  --query 'SecretString' \
  --output text)

export AWS_REGION
export DB_HOST=$(echo "${SECRET_JSON}" | python3 -c "import sys,json; print(json.loads(sys.stdin.read())['host'])")
export DB_USER=$(echo "${SECRET_JSON}" | python3 -c "import sys,json; print(json.loads(sys.stdin.read())['username'])")
export DB_PASS=$(echo "${SECRET_JSON}" | python3 -c "import sys,json; print(json.loads(sys.stdin.read())['password'])")
export REDIS_HOST="${REDIS_ENDPOINT}"

node app.js &

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 -s || true
