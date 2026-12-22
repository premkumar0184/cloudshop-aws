# CloudShop Build Progress

Honest tracker reflecting actual provisioned AWS state as of **2026-12-22** (`ap-southeast-2`).

| Step | Component | Status | Notes / Proof |
| --- | --- | --- | --- |
| **#0** | CLI Profile, IAM, `ADR.md` | ✅ Complete | `cloudshop` profile configured (`ap-southeast-2`); `ADR.md` maintained |
| **#1** | VPC, 6 Subnets, NAT GW, SGs | ✅ Complete | Multi-AZ fixed: 3 subnets in `2a`, 3 in `2b` ([troubleshooting](troubleshooting.md#5-all-6-subnets-created-in-ap-southeast-2a-multi-az-fix)) |
| **#2** | IAM Roles, KMS CMK, Secrets Manager | ✅ Complete | `alias/CloudShop-CMK`, `ec2-trust-policy.json`, `lambda-trust-policy.json`, `AWSServiceRoleForAutoScaling` |
| **#3** | S3 Buckets & Encrypted EFS | ✅ Complete | 3 buckets + KMS/lifecycle policies; EFS mount targets `available` in `2a` & `2b`. S3 Transfer Acceleration skipped (documented in `ADR-013`) |
| **#4** | RDS MySQL, DynamoDB, ElastiCache Redis | ✅ Complete | `cloudshop-mysql` (`db.t3.micro`), `Cloudshop-Sessions`, `cloudshop-redis-001` (`cache.t3.micro`) |
| **#5** | Launch Template, ALB, Target Group, ASG | ✅ Complete | `Cloudshop-ALB` (Active, 2 AZs), `Cloudshop-ASG` (2/2 Healthy, min=1/desired=2/max=4), 2 private `t2.micro` instances (`2/2 checks passed`). Proof in `images/` |
| **#6** | CloudFront CDN & Route 53 Failover | ⏳ Pending | — |
| **#7** | Serverless Order Pipeline (SQS, SNS, Lambda, Step Functions, API GW) | ⏳ Pending | — |
| **#8** | Monitoring, Logging & Compliance (CloudWatch, CloudTrail, Config) | ⏳ Pending | — |
| **#9** | Analytics Pipeline (Kinesis Firehose, Glue, Athena) | ⏳ Pending | — |
| **#10** | Security Hardening (WAF, Systems Manager) | ⏳ Pending | — |
| **#11** | Infrastructure as Code (CloudFormation) | ⏳ Pending | — |
| **#12** | Cost Optimization Review | ⏳ Pending | — |
| **Secret** | ECS Fargate Microservice & Budget Alerts | ⏳ Pending | — |
| **Cleanup** | Full Teardown & Zero-Leftover Verification | ⏳ Pending | Will run `./scripts/cleanup-check.sh` and attach Cost Explorer proof |
