# CloudFormation Templates (`cloudformation/`)

Step #11 codifies the CloudShop infrastructure as repeatable YAML stacks using cross-stack exports (`Fn::ImportValue`).

## Planned Files
- `templates/cloudshop-network.yaml` — VPC, 6 Multi-AZ subnets, route tables, IGW, NAT Gateway, and security groups
- `templates/cloudshop-app.yaml` — Launch Template, ALB, Target Group, and Auto Scaling Group importing network exports
- `parameters/` — Environment-specific parameter files (e.g., `dev-ap-southeast-2.json`)

## Deployment Order
1. Deploy `cloudshop-network.yaml` first (exports VPC ID, subnet IDs, and security group IDs).
2. Deploy `cloudshop-app.yaml` second (consumes exports via `Fn::ImportValue`).

```bash
aws cloudformation create-stack \
  --stack-name cloudshop-network \
  --template-body file://cloudformation/templates/cloudshop-network.yaml \
  --region ap-southeast-2 \
  --profile cloudshop
```
