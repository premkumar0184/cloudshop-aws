# CloudShop — Highly Available Multi-AZ E-Commerce Infrastructure on AWS

Production-style, 3-tier, Multi-AZ e-commerce architecture built hands-on in **`ap-southeast-2` (Sydney)** using the AWS CLI and Console, designed to mirror real cloud engineering workflows: least-privilege IAM, envelope encryption with KMS, isolated network tiers, shared storage, relational + NoSQL + cache data layers, event-driven serverless processing, observability, security hardening, and CloudFormation IaC.

> **Live Build Status:** Steps **#0 – #5 complete** (verified with live AWS Console screenshots below). Next up: Step **#6** (CloudFront & Route 53). See [docs/progress.md](docs/progress.md) for the exact step-by-step tracker.

---

## Architecture Overview

```mermaid
flowchart TB
  User(["Users / Clients"]) --> CF["CloudFront CDN\n(Step #6)"]
  User --> R53["Route 53 Failover\n(Step #6)"]
  R53 -->|Primary| WAF["AWS WAF\n(Step #10)"]
  R53 -.->|Secondary Failover| S3Assets["S3 Assets / Maintenance\ncloudshop-assets-*"]
  WAF --> ALB["Application Load Balancer\nCloudshop-ALB-SG"]

  subgraph VPC["Cloudshop-vpc · 10.0.0.0/16 · ap-southeast-2"]
    subgraph AZa["Availability Zone: ap-southeast-2a"]
      PubA["Public Subnet 1A\n10.0.1.0/24\nNAT Gateway"]
      AppA["Private App Subnet 1a\n10.0.3.0/24\nEC2 ASG + EFS Mount"]
      DataA["Private Data Subnet 1a\n10.0.5.0/24\nRDS MySQL · ElastiCache Redis"]
    end

    subgraph AZb["Availability Zone: ap-southeast-2b"]
      PubB["Public Subnet 1B\n10.0.2.0/24\nALB Node"]
      AppB["Private App Subnet 1b\n10.0.4.0/24\nEC2 ASG + EFS Mount"]
      DataB["Private Data Subnet 1b\n10.0.6.0/24\nMulti-AZ Ready"]
    end
  end

  ALB --> AppA
  ALB --> AppB
  AppA --> DataA
  AppB --> DataA
  AppA <--> EFS["Amazon EFS (KMS Encrypted)\nMount targets in 2a & 2b"]
  AppB <--> EFS
  AppA --> DDB["DynamoDB\nCloudshop-Sessions"]
  AppB --> DDB
  AppA --> S3Logs["S3 Logs & Analytics"]
  AppA --> SM["Secrets Manager & KMS\nalias/CloudShop-CMK"]

  subgraph Serverless["Event-Driven Pipeline (Step #7)"]
    APIGW["API Gateway"] --> SQS["SQS Order Queue"] --> Lambda["Lambda Workers"] --> SFN["Step Functions"] --> SNS["SNS Notifications"]
  end

  subgraph Obs["Observability & Analytics (Steps #8–#9)"]
    CW["CloudWatch · Config · CloudTrail"]
    Firehose["Kinesis Firehose → S3 → Athena"]
  end

  AppA --> APIGW
  AppA --> CW
  AppA --> Firehose
```

---

## Why This Repo Is Organized for Proof of Work

Rather than dumping tutorial YAML into one commit, this repository separates **real configuration artifacts**, **live sanitized verification logs**, **real debugging notes**, and **step-by-step console screenshots**:

| Path | Contents |
| --- | --- |
| [app/](app/) | Node.js/Express API (`app.js`), `package.json`, and parameterized `user-data.sh` |
| [policies/](policies/) | Actual IAM trust policies (`iam/`) and S3 encryption/lifecycle policies (`s3/`) used in the build |
| [cloudformation/](cloudformation/) | Reusable YAML stacks (Step #11) |
| [serverless/](serverless/) | Lambda handlers, Step Functions state machines, API Gateway specs (Step #7) |
| [analytics/](analytics/) | Kinesis Firehose config & Athena SQL queries (Step #9) |
| [ecs/](ecs/) | Secret Mission: ECS Fargate microservice task definitions |
| [scripts/](scripts/) | Read-only AWS inventory (`verify-infra.sh`) and post-teardown check (`cleanup-check.sh`) |
| [docs/ADR.md](docs/ADR.md) | Architecture Decision Record with GCP → AWS mappings & trade-offs |
| [docs/architecture.md](docs/architecture.md) | Detailed CIDR plan, security group matrix, and Region notes |
| [docs/troubleshooting.md](docs/troubleshooting.md) | **Real errors encountered & exact fixes** from building in `ap-southeast-2` |
| [docs/verification.md](docs/verification.md) | Sanitized live AWS CLI inventory outputs |
| [docs/progress.md](docs/progress.md) | Honest build tracker (completed vs. in-progress vs. upcoming) |
| [docs/cost-report.md](docs/cost-report.md) | Estimated vs. actual cost tracking & teardown log |
| [images/](images/) | Live AWS Console proof screenshots embedded directly in this README |
| [docs/screenshots/](docs/screenshots/) | Per-step screenshot checklist & folders for upcoming Steps #6–#13 |

---

## Real Issues I Hit & Fixed (Highlights)

Full write-up with exact error messages and commands in [docs/troubleshooting.md](docs/troubleshooting.md):

1. **Missing Auto Scaling Service-Linked Role (`NoSuchEntity`)** — `AWSServiceRoleForAutoScaling` did not exist on the fresh project; created it explicitly with `aws iam create-service-linked-role`.
2. **Region Mismatch (`IllegalLocationConstraintException`)** — Reference guides default to `us-east-1`, but this project is locked to **`ap-southeast-2`**. Adapted all S3 `create-bucket` calls with `--create-bucket-configuration LocationConstraint=ap-southeast-2` and every subsequent service command to Sydney.
3. **S3 Transfer Acceleration Blocked (`AccessDenied`)** — `PutBucketAccelerateConfiguration` was denied under the managed AWS experience policy/plan; verified normal S3 API access worked, skipped the optional feature, and documented the decision in `ADR-013`.
4. **KMS Key Validation Error on EFS** — Resolved the CMK UUID (`alias/CloudShop-CMK`) via `aws kms list-aliases` before creating the encrypted EFS filesystem.
5. **Single-AZ Subnet Catch → Full Multi-AZ Remediation** — Discovered all 6 subnets (`1A/1a` and `1B/1b`) had initially landed in `ap-southeast-2a`, which would block EFS multi-AZ mount targets, ALB, and RDS Multi-AZ. Safely deleted the three empty `1b`/`1B` subnets, recreated them in **`ap-southeast-2b`** with matching CIDRs and tags, re-associated route tables, enabled `map-public-ip-on-launch` on `Cloudshop-public-1B`, and verified **both EFS mount targets `available` across `2a` & `2b`**.

---

## Live Deployment Screenshots

All screenshots below were captured directly from the AWS Console in **`ap-southeast-2` (Sydney)** during the build.

### Compute Layer — ALB, Auto Scaling & Private EC2 Fleet (Step #5)

#### Application Load Balancer (`Cloudshop-ALB`)
Internet-facing Layer 7 ALB deployed across both **public subnets** (`ap-southeast-2a` and `ap-southeast-2b`) in `Cloudshop-vpc`. Routes incoming traffic to `CloudShop-AppTG` with `/health` checks (HTTP 200, healthy threshold `2`, 30s interval) and path-based routing rules (`/api/*` forwarded to the EC2 app tier; `/static/*` redirected with HTTP 301 toward CloudFront edge caching).

![Cloudshop-ALB Active across two Availability Zones](images/Load_balancer.png)

#### Auto Scaling Group (`Cloudshop-ASG`)
Maintains **2/2 healthy** instances across **2 Availability Zones** using `Cloudshop-LaunchTemplate`, with scaling bounds `min=1, desired=2, max=4` (`ADR-011`). Uses **Elastic Load Balancing health checks**, a **target tracking scaling policy** (`ASGAverageCPUUtilization` at `60%`), and a **scheduled action** (`scale-up-business-hours`) for predictable weekday traffic spikes.

![Cloudshop-ASG 2/2 Healthy across two Availability Zones](images/ASG2.png)

#### Running Private EC2 Instances (Defense in Depth)
Two `t2.micro` instances running with **`2/2 checks passed`**, evenly distributed across **`ap-southeast-2a`** and **`ap-southeast-2b`**. Neither instance has a **Public IPv4** or **Public DNS**, confirming they live inside the isolated **private app subnets**—reachable only through `Cloudshop-ALB` (`Cloudshop-ALB-SG` → `Cloudshop-APP-SG`), with outbound package/API traffic flowing through the NAT Gateway.

![EC2 Instances running in private subnets across 2a and 2b](images/EC2_instances_running.png)

---

### Database & Caching Layer (Step #4)

CloudShop pairs three complementary managed data stores inside the private data tier (`Cloudshop-Data-SG`, allowing MySQL `3306` and Redis `6379` from `Cloudshop-APP-SG` only):

#### RDS MySQL (`cloudshop-mysql`)
Relational store for products and orders on `db.t3.micro` (MySQL Community `8.4.13`, `20 GiB gp2` with storage autoscaling up to `1000 GiB`). Deployed as Single-AZ in `ap-southeast-2a` for lab cost control with Multi-AZ promotion supported (`ADR-008`), **no public access**, automated backups, **encryption at rest** using `CloudShop-CMK`, and **master credentials managed in AWS Secrets Manager** (encrypted with the same CMK—no hardcoded passwords).

![RDS MySQL cloudshop-mysql Available with CMK encryption and Secrets Manager](images/RDS_MySQL.png)

#### DynamoDB (`Cloudshop-Sessions`)
Low-latency key-value store for user sessions (`ADR-009`), running in **On-demand** capacity mode so it scales automatically without over-provisioning. Configured with **Customer Managed Key encryption** (`CloudShop-CMK`) and **Time to Live (TTL)** enabled (`expiresAT`) to expire stale session items automatically without background cleanup jobs. *(Note: table uses `premk0184` as the string partition key in this build; the guide's schema uses `sessionId`.)*

![DynamoDB Cloudshop-Sessions Active with On-demand, TTL, and CMK encryption](images/dynamoDB.png)

#### ElastiCache Redis (`cloudshop-redis`)
Single-node in-memory cache (`cache.t3.micro`, Redis `7.1.0`, cluster mode disabled) inside `cloudshop-cache-subnet-group` and protected by `Cloudshop-Data-SG`. Implements **lazy loading** (`ADR-010`): the Express API checks Redis first and falls back to RDS MySQL on a cache miss, populating Redis with a 5-minute TTL. Both **encryption at rest** (`CloudShop-CMK`) and **encryption in transit** (`Required`) are enabled.

![ElastiCache Redis cloudshop-redis Available with encryption at rest and in transit](images/redis.png)

<details>
<summary><strong>Additional Evidence (ASG Activity History & Elastic IPs)</strong></summary>

#### ASG Launch Activity History
Shows `Cloudshop-ASG` scaling automatically from `0 → 2` instances right after creation, confirming both EC2 launches succeeded cleanly across the private app subnets.

![Cloudshop-ASG Activity History showing 2 successful launches](images/ASG.png)

#### Allocated Elastic IP Addresses
Shows the 3 allocated IPv4 Elastic IPs in `ap-southeast-2`. *(Remember to audit & release any unassociated Elastic IPs during teardown in Step #12/Cleanup so no idle IPv4 charges accrue.)*

![Elastic IP addresses in ap-southeast-2](images/elastic_ip_addresses.png)

</details>

---

## Currently Provisioned (Verified in `ap-southeast-2`)

- **VPC & Networking:** `Cloudshop-vpc` (`10.0.0.0/16`), 6 subnets split 3/3 across `ap-southeast-2a` & `ap-southeast-2b`, public & private route tables, tiered security groups (`Cloudshop-ALB-SG`, `Cloudshop-APP-SG`, `Cloudshop-Data-SG`, `EFS-SG`)
- **Security & Encryption:** IAM roles & instance profiles, `alias/CloudShop-CMK` KMS key, Secrets Manager DB credentials
- **Storage:** 3 S3 buckets (`cloudshop-assets-*`, `cloudshop-logs-*`, `cloudshop-analytics-*`) with KMS-only upload enforcement and lifecycle rules; encrypted `CloudShop-EFS` with mount targets `available` in both AZs
- **Databases & Cache:** RDS MySQL (`cloudshop-mysql`, `db.t3.micro`, MySQL `8.4.13`, CMK + Secrets Manager), DynamoDB (`Cloudshop-Sessions`, On-demand + TTL + CMK), ElastiCache Redis (`cloudshop-redis`, `cache.t3.micro`, Redis `7.1.0`, encrypted at rest & in transit)
- **Compute:** `Cloudshop-LaunchTemplate`, `Cloudshop-ALB` (Active, Internet-facing, 2 AZs), `Cloudshop-ASG` (2/2 Healthy, min=1/desired=2/max=4, target tracking + scheduled scaling), 2 running private `t2.micro` EC2 instances (`2/2 checks passed`)

See full sanitized CLI output in [docs/verification.md](docs/verification.md).

---

## Quick Verification Scripts

```bash
# Read-only inventory of live resources (account ID auto-redacted)
AWS_PROFILE=cloudshop ./scripts/verify-infra.sh

# Post-cleanup check to confirm no billable resources remain
AWS_PROFILE=cloudshop ./scripts/cleanup-check.sh
```

---

## Security Hygiene

See [SECURITY.md](SECURITY.md) for redaction rules. No credentials, passwords, secret values, unredacted account IDs, or external guide text are committed to this repository.
