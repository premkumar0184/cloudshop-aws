# Cost Report & Teardown Log

## Reference Estimate vs. Actual Spend

| Category | Lab Estimate | Actual Spend (USD) | Notes |
| --- | --- | --- | --- |
| NAT Gateway (`ap-southeast-2`) | ~\$3–\$5 | _TBD_ | Single NAT Gateway in `public-1A` (`ADR-002`) |
| RDS MySQL (`db.t3.micro`, Single-AZ) | ~\$1–\$3 | _TBD_ | Free tier / sandbox credits apply depending on plan |
| ElastiCache Redis (`cache.t3.micro`) | ~\$1–\$3 | _TBD_ | Single-node cluster |
| EC2 ASG + ALB + EFS | ~\$3–\$6 | _TBD_ | Torn down right after verification |
| S3, DynamoDB, KMS, Secrets Manager, CloudWatch | ~\$1–\$3 | _TBD_ | Minimal usage |
| **Total** | **\$15.00 – \$20.00** | **_TBD_** | Update after Cost Explorer check post-cleanup |

## Teardown Checklist
- [ ] Run `./scripts/cleanup-check.sh` and paste the empty output below
- [ ] Add Cost Explorer screenshot to `docs/screenshots/12-cost-cleanup/`
- [ ] Confirm zero unexpected charges after 24 hours
