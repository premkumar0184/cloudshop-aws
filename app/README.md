# CloudShop Backend API (`app/`)

Lightweight Node.js/Express API deployed onto EC2 instances in the private app tier via Launch Template `user-data.sh`.

> **Note:** The CloudShop architecture lab focuses on AWS infrastructure rather than a full frontend storefront. This minimal API exists to validate ALB health checks, Secrets Manager credential retrieval, RDS MySQL queries, and ElastiCache Redis lazy-loading.

## Endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | ALB target group health check (`200 { "status": "healthy" }`) |
| `GET` | `/api/products` | Checks Redis (`products` key); on miss queries RDS MySQL and caches for 300s |

## Environment Variables (Injected at Boot)

| Variable | Source |
| --- | --- |
| `DB_HOST` | AWS Secrets Manager (`CloudShop/DB/Credentials`) |
| `DB_USER` | AWS Secrets Manager (`CloudShop/DB/Credentials`) |
| `DB_PASS` | AWS Secrets Manager (`CloudShop/DB/Credentials`) |
| `REDIS_HOST` | ElastiCache Redis primary endpoint |
| `AWS_REGION` | Defaults to `ap-southeast-2` |

## Files
- `package.json` — Node.js dependencies (`express`, `mysql2`, `redis`)
- `app.js` — Express server with MySQL pool & Redis client
- `user-data.sh` — Parameterized EC2 bootstrap script (replace `<EFS_ID>` and `<REDIS_ENDPOINT>` placeholders or inject via IaC)
