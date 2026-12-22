# Screenshot Evidence Checklist

Store screenshots inside the matching step folder using short, descriptive names (`01-vpc-resource-map.png`, `02-subnets-multi-az.png`, etc.).

> **Before committing any screenshot:** blur or crop your **12-digit AWS account ID**, personal email, billing details, access keys, and any Secrets Manager secret values.

| Folder | Recommended Proof Screenshots | Priority |
| --- | --- | --- |
| `00-setup/` | `01-cli-profile-region.png` (`aws configure list`), `02-iam-mfa-enabled.png` | Nice to have |
| `01-vpc-networking/` | `01-vpc-resource-map.png`, `02-subnets-multi-az-2a-2b.png`, `03-security-groups.png`, `04-nat-gateway.png` | **Must have** |
| `02-iam-kms-secrets/` | `01-iam-roles-list.png`, `02-kms-cmk-alias.png`, `03-secrets-manager-entry.png` *(hide value!)* | High |
| `03-storage-s3-efs/` | `01-s3-three-buckets.png`, `02-s3-lifecycle-rule.png`, `03-efs-mount-targets-multi-az.png` | **Must have** |
| `04-databases/` | `01-rds-mysql-available.png`, `02-dynamodb-sessions-table.png`, `03-elasticache-redis-available.png` | **Must have** |
| `05-compute-alb-asg/` | `01-launch-template.png`, `02-alb-healthy-targets.png`, `03-asg-instances-2az.png`, `04-curl-health-products.png` | **Must have** |
| `06-cdn-dns/` | `01-cloudfront-deployed.png`, `02-route53-failover-records.png` | High |
| `07-serverless/` | `01-sqs-sns-topics.png`, `02-lambda-functions.png`, `03-step-functions-execution-graph.png`, `04-api-gateway-test.png` | **Must have** |
| `08-monitoring/` | `01-cloudwatch-dashboard.png`, `02-cloudwatch-alarms.png`, `03-cloudtrail-config.png` | High |
| `09-analytics/` | `01-kinesis-firehose.png`, `02-athena-query-results.png` | High |
| `10-security-waf-ssm/` | `01-waf-web-acl.png`, `02-ssm-session-manager.png` | High |
| `11-cloudformation/` | `01-stacks-create-complete.png`, `02-stack-resources-tab.png` | **Must have** |
| `12-cost-cleanup/` | `01-cost-explorer-summary.png`, `02-cleanup-check-clean.png` | **Must have** |
| `13-ecs-fargate/` | `01-ecs-cluster-running.png`, `02-budget-alert.png` | Bonus |

Once you drop screenshots into these folders, embed the top 4–6 highlights directly in the root [README.md](../../README.md) with:
```markdown
![Multi-AZ EFS Mount Targets](docs/screenshots/03-storage-s3-efs/03-efs-mount-targets-multi-az.png)
```
