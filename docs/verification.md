# Live Infrastructure Verification Log

Captured directly from **`ap-southeast-2`** via AWS CLI (`--profile cloudshop`). Account IDs and secrets are excluded/redacted. Reproduce at any time with `./scripts/verify-infra.sh`.

## Snapshot — 2026-12-22 (Steps #0 – #5 Complete)

### VPC
```text
+-----------------------+-----------------+--------+-----------------+
|  vpc-04be62268604c9bea|  10.0.0.0/16    |  False |  Cloudshop-vpc  |
+-----------------------+-----------------+--------+-----------------+
```

### Subnets (3 in `ap-southeast-2a`, 3 in `ap-southeast-2b`)
```text
+---------------------------+------------------+--------------+--------+-----------------------------+
|  subnet-089591d3a9dc9f640 |  ap-southeast-2a |  10.0.1.0/24 |  True  |  Cloudshop-public-1A        |
|  subnet-0380326fc06eadc74 |  ap-southeast-2b |  10.0.2.0/24 |  True  |  Cloudshop-public-1B        |
|  subnet-0375666f50db4e66c |  ap-southeast-2a |  10.0.3.0/24 |  False |  Cloudshop-private-app-1a   |
|  subnet-026a8e7ca5d32c490 |  ap-southeast-2b |  10.0.4.0/24 |  False |  Cloudshop-private-app-1b   |
|  subnet-0834214b075c990eb |  ap-southeast-2a |  10.0.5.0/24 |  False |  Cloudshop-private-data-1a  |
|  subnet-0e872098a2b66ddec |  ap-southeast-2b |  10.0.6.0/24 |  False |  Cloudshop-private-data-1b  |
+---------------------------+------------------+--------------+--------+-----------------------------+
```

### Security Groups
```text
+-----------------------+--------------------+--------------------------------------------+
|  sg-0283c851209e26e9b |  Cloudshop-ALB-SG  |  Allow HTTP/HTTPS traffic from Internet    |
|  sg-095e894182bbd5172 |  Cloudshop-APP-SG  |  Allow HTTP/HTTPS from ALB only.           |
|  sg-018dd8fe40421ccf9 |  EFS-SG            |  Allow NFS from app tier                   |
|  sg-0defcbc98c57808b4 |  Cloudshop-Data-SG |  Allow MySQL and Redis from App tier only  |
+-----------------------+--------------------+--------------------------------------------+
```

### S3 Buckets
```text
cloudshop-analytics-prem-20261222
cloudshop-assets-prem-20261222
cloudshop-logs-prem-20261222
```

### Encrypted EFS & Multi-AZ Mount Targets
```text
+-----------------------+-----------------+------------+-------+
|  fs-0decec1ae4ec5d37c |  CloudShop-EFS  |  available |  True |
+-----------------------+-----------------+------------+-------+

+-------------------------+----------------------------+------------------+------------+
|  fsmt-07d152e9e7512d593 |  subnet-0375666f50db4e66c  |  ap-southeast-2a |  available |
|  fsmt-02673179099e40904 |  subnet-026a8e7ca5d32c490  |  ap-southeast-2b |  available |
+-------------------------+----------------------------+------------------+------------+
```

### Databases & Cache (Confirmed via Console Screenshots)
```text
RDS MySQL:          cloudshop-mysql       | MySQL 8.4.13 | db.t3.micro    | Available | MultiAZ: No | KMS: CloudShop-CMK | Secrets Manager: Active
DynamoDB:           Cloudshop-Sessions    | On-demand    | TTL: expiresAT | Active    | KMS: CloudShop-CMK | PK: premk0184 (String)
ElastiCache Redis:  cloudshop-redis       | Redis 7.1.0  | cache.t3.micro | Available | At-rest: Enabled (CMK) | In-transit: Required | SG: Cloudshop-Data-SG
```

### Compute (Confirmed via Console Screenshots)
```text
Launch Template:    Cloudshop-LaunchTemplate | Version: Default
ALB:                Cloudshop-ALB            | Application | Internet-facing | Active | 2 AZs (ap-southeast-2a, ap-southeast-2b)
Auto Scaling Group: Cloudshop-ASG            | Desired: 2 | Min: 1 | Max: 4 | 2/2 Healthy | Scheduled action configured
EC2 Instances:      2 x t2.micro             | Running | 2/2 checks passed | ap-southeast-2a & ap-southeast-2b | No Public IPv4 (private subnets)
```

---

## Endpoint Verification (Add `curl` output next)
- `curl -i http://<ALB_DNS>/health`
- `curl -i http://<ALB_DNS>/api/products`
