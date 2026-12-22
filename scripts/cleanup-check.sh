#!/usr/bin/env bash
set -euo pipefail

# Post-teardown verification script: confirms no billable CloudShop resources remain.
# Usage: AWS_PROFILE=cloudshop ./scripts/cleanup-check.sh

PROFILE="${AWS_PROFILE:-cloudshop}"
REGION="${AWS_REGION:-ap-southeast-2}"

echo "CloudShop Post-Cleanup Audit — Region: ${REGION}"
echo "Checked at: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

echo -e "\n[1] NAT Gateways (should be empty):"
aws ec2 describe-nat-gateways --region "$REGION" --profile "$PROFILE" \
  --filter Name=state,Values=available,pending \
  --query "NatGateways[].[NatGatewayId,State,SubnetId]" --output table

echo -e "\n[2] Elastic IPs (should be empty):"
aws ec2 describe-addresses --region "$REGION" --profile "$PROFILE" \
  --query "Addresses[].[AllocationId,PublicIp,AssociationId]" --output table

echo -e "\n[3] Running EC2 Instances (should be empty):"
aws ec2 describe-instances --region "$REGION" --profile "$PROFILE" \
  --filters Name=instance-state-name,Values=running,pending \
  --query "Reservations[].Instances[].[InstanceId,InstanceType,State.Name]" --output table

echo -e "\n[4] Load Balancers (should be empty):"
aws elbv2 describe-load-balancers --region "$REGION" --profile "$PROFILE" \
  --query "LoadBalancers[].[LoadBalancerName,State.Code]" --output table

echo -e "\n[5] RDS Instances (should be empty):"
aws rds describe-db-instances --region "$REGION" --profile "$PROFILE" \
  --query "DBInstances[].[DBInstanceIdentifier,DBInstanceStatus]" --output table

echo -e "\n[6] ElastiCache Clusters (should be empty):"
aws elasticache describe-cache-clusters --region "$REGION" --profile "$PROFILE" \
  --query "CacheClusters[].[CacheClusterId,CacheClusterStatus]" --output table

echo -e "\n[7] EFS File Systems (should be empty):"
aws efs describe-file-systems --region "$REGION" --profile "$PROFILE" \
  --query "FileSystems[].[FileSystemId,Name,LifeCycleState]" --output table

echo -e "\n[8] DynamoDB Tables (should be empty):"
aws dynamodb list-tables --region "$REGION" --profile "$PROFILE" --output table

echo -e "\n[9] Remaining CloudShop S3 Buckets (should be empty):"
aws s3 ls --profile "$PROFILE" | grep -i cloudshop || echo "None"
