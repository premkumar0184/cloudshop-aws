#!/usr/bin/env bash
set -euo pipefail

# Read-only inventory script for CloudShop (auto-redacts 12-digit AWS account IDs).
# Usage: AWS_PROFILE=cloudshop ./scripts/verify-infra.sh

PROFILE="${AWS_PROFILE:-cloudshop}"
REGION="${AWS_REGION:-ap-southeast-2}"

redact() {
  sed -E 's/[0-9]{12}/<ACCOUNT_ID>/g'
}

echo "CloudShop Live Verification — Region: ${REGION} | Profile: ${PROFILE}"
echo "Captured at: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

echo -e "\n=== VPC ==="
aws ec2 describe-vpcs --region "$REGION" --profile "$PROFILE" \
  --filters Name=isDefault,Values=false \
  --query "Vpcs[].[VpcId,CidrBlock,Tags[?Key=='Name'].Value|[0]]" --output table | redact

echo -e "\n=== SUBNETS (Multi-AZ Check) ==="
aws ec2 describe-subnets --region "$REGION" --profile "$PROFILE" \
  --query "Subnets[].[SubnetId,AvailabilityZone,CidrBlock,MapPublicIpOnLaunch,Tags[?Key=='Name'].Value|[0]]" --output table | redact

echo -e "\n=== SECURITY GROUPS ==="
aws ec2 describe-security-groups --region "$REGION" --profile "$PROFILE" \
  --query "SecurityGroups[?GroupName!='default'].[GroupId,GroupName,Description]" --output table | redact

echo -e "\n=== S3 BUCKETS ==="
aws s3 ls --profile "$PROFILE" | grep -i cloudshop | redact || true

echo -e "\n=== EFS & MOUNT TARGETS ==="
aws efs describe-file-systems --region "$REGION" --profile "$PROFILE" \
  --query "FileSystems[].[FileSystemId,Name,LifeCycleState,Encrypted]" --output table | redact

for FS_ID in $(aws efs describe-file-systems --region "$REGION" --profile "$PROFILE" --query "FileSystems[].FileSystemId" --output text); do
  aws efs describe-mount-targets --region "$REGION" --profile "$PROFILE" --file-system-id "$FS_ID" \
    --query "MountTargets[].[MountTargetId,SubnetId,AvailabilityZoneName,LifeCycleState]" --output table | redact
done

echo -e "\n=== RDS INSTANCES ==="
aws rds describe-db-instances --region "$REGION" --profile "$PROFILE" \
  --query "DBInstances[].[DBInstanceIdentifier,Engine,DBInstanceClass,DBInstanceStatus,MultiAZ]" --output table | redact

echo -e "\n=== DYNAMODB TABLES ==="
aws dynamodb list-tables --region "$REGION" --profile "$PROFILE" --output table | redact

echo -e "\n=== ELASTICACHE CLUSTERS ==="
aws elasticache describe-cache-clusters --region "$REGION" --profile "$PROFILE" \
  --query "CacheClusters[].[CacheClusterId,Engine,CacheNodeType,CacheClusterStatus]" --output table | redact

echo -e "\n=== LAUNCH TEMPLATES ==="
aws ec2 describe-launch-templates --region "$REGION" --profile "$PROFILE" \
  --query "LaunchTemplates[].[LaunchTemplateName,LatestVersionNumber]" --output table | redact

echo -e "\n=== LOAD BALANCERS ==="
aws elbv2 describe-load-balancers --region "$REGION" --profile "$PROFILE" \
  --query "LoadBalancers[].[LoadBalancerName,Scheme,State.Code,Type]" --output table | redact

echo -e "\n=== AUTO SCALING GROUPS ==="
aws autoscaling describe-auto-scaling-groups --region "$REGION" --profile "$PROFILE" \
  --query "AutoScalingGroups[].[AutoScalingGroupName,MinSize,DesiredCapacity,MaxSize]" --output table | redact
