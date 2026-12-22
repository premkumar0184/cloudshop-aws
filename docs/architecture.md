# CloudShop Architecture Specification

## Region & Environment
- **AWS Region:** `ap-southeast-2` (Sydney) — enforced by the project's single-Region configuration
- **VPC CIDR:** `10.0.0.0/16` (`Cloudshop-vpc`)
- **Availability Zones:** `ap-southeast-2a` and `ap-southeast-2b`

## Subnet Plan (3-Tier, Multi-AZ)

| Name | AZ | CIDR | Tier | Auto-Assign Public IP | Route Table |
| --- | --- | --- | --- | --- | --- |
| `Cloudshop-public-1A` | `ap-southeast-2a` | `10.0.1.0/24` | Public | `True` | `Cloudshop-public-RT` |
| `Cloudshop-public-1B` | `ap-southeast-2b` | `10.0.2.0/24` | Public | `True` | `Cloudshop-public-RT` |
| `Cloudshop-private-app-1a` | `ap-southeast-2a` | `10.0.3.0/24` | Private App | `False` | `Cloudshop-private-RT` |
| `Cloudshop-private-app-1b` | `ap-southeast-2b` | `10.0.4.0/24` | Private App | `False` | `Cloudshop-private-RT` |
| `Cloudshop-private-data-1a` | `ap-southeast-2a` | `10.0.5.0/24` | Private Data | `False` | `Cloudshop-private-RT` |
| `Cloudshop-private-data-1b` | `ap-southeast-2b` | `10.0.6.0/24` | Private Data | `False` | `Cloudshop-private-RT` |

## Security Group Matrix

| Security Group | Tier | Allowed Inbound Traffic |
| --- | --- | --- |
| `Cloudshop-ALB-SG` | Public | HTTP (80) / HTTPS (443) from internet |
| `Cloudshop-APP-SG` | Private App | HTTP/HTTPS from `Cloudshop-ALB-SG` only |
| `EFS-SG` | Shared Storage | NFS (2049) from `Cloudshop-APP-SG` |
| `Cloudshop-Data-SG` | Private Data | MySQL (3306) and Redis (6379) from `Cloudshop-APP-SG` only |

## Storage & Encryption
- **KMS CMK:** `alias/CloudShop-CMK` (envelope encryption across S3, EFS, RDS, Secrets Manager)
- **S3 Buckets:**
  - `cloudshop-assets-prem-20261222` — KMS-only uploads enforced via `policies/s3/bucket-policy.json`; lifecycle transition Standard → Standard-IA (30d) → Glacier (90d) → Expire (365d)
  - `cloudshop-logs-prem-20261222` — ALB, VPC Flow, and app logs
  - `cloudshop-analytics-prem-20261222` — Kinesis Firehose / Athena target
- **EFS:** `CloudShop-EFS` (encrypted with `alias/CloudShop-CMK`), mount targets in both `ap-southeast-2a` and `ap-southeast-2b`
