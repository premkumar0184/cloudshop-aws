# Real Issues Hit & Fixed

Every entry below is an actual error encountered while building CloudShop in **`ap-southeast-2`**, kept intentionally as proof of real hands-on debugging.

---

### 1. `NoSuchEntity` for `AWSServiceRoleForAutoScaling`
- **Command:**
  ```bash
  aws iam get-role --role-name AWSServiceRoleForAutoScaling --profile cloudshop
  ```
- **Error:**
  ```text
  An error occurred (NoSuchEntity) when calling the GetRole operation:
  The role with name AWSServiceRoleForAutoScaling cannot be found.
  ```
- **Root Cause:** Fresh AWS projects don't have the EC2 Auto Scaling service-linked role until an ASG is created for the first time.
- **Fix:** Created the service-linked role explicitly:
  ```bash
  aws iam create-service-linked-role \
    --aws-service-name autoscaling.amazonaws.com \
    --profile cloudshop
  ```

---

### 2. S3 Bucket Name Placeholder Passed Literally
- **Error:**
  ```text
  aws: [ERROR]: Unknown options: identifier, e.g., jsmith, unique
  ```
- **Root Cause:** Copied placeholder text containing spaces into `--bucket`. S3 bucket names must be globally unique, lowercase, with only letters, numbers, and hyphens.
- **Fix:** Used a clean unique suffix: `cloudshop-assets-prem-20261222`.

---

### 3. `IllegalLocationConstraintException` (Region Mismatch: `us-east-1` vs `ap-southeast-2`)
- **Command:**
  ```bash
  aws s3api create-bucket --bucket cloudshop-assets-prem-20261222 --profile cloudshop
  ```
- **Error:**
  ```text
  An error occurred (IllegalLocationConstraintException) when calling the CreateBucket operation:
  The unspecified location constraint is incompatible for the region specific endpoint this request was sent to.
  ```
- **Root Cause:** The lab instructions assume `us-east-1` (where `LocationConstraint` must be omitted), whereas `~/.aws/config` for the `cloudshop` profile targets **`ap-southeast-2`** (Sydney).
- **Fix:** Passed explicit Region and location constraint:
  ```bash
  aws s3api create-bucket \
    --bucket cloudshop-assets-prem-20261222 \
    --region ap-southeast-2 \
    --create-bucket-configuration LocationConstraint=ap-southeast-2 \
    --profile cloudshop
  ```

---

### 4. `AccessDenied` on S3 Transfer Acceleration
- **Command:**
  ```bash
  aws s3api put-bucket-accelerate-configuration \
    --bucket cloudshop-assets-prem-20261222 \
    --accelerate-configuration Status=Enabled \
    --profile cloudshop
  ```
- **Error:**
  ```text
  An error occurred (AccessDenied) when calling the PutBucketAccelerateConfiguration operation: Access Denied
  ```
- **Root Cause:** Managed policy/SCP or plan-tier restriction in the new AWS experience blocked `PutBucketAccelerateConfiguration`, while standard S3 operations worked.
- **Resolution:** Skipped S3 Transfer Acceleration (an optional edge-upload optimization with extra per-GB cost) and recorded the decision in `ADR-013`.

---

### 5. `ValidationException` Passing S3 Name as EFS `--kms-key-id`
- **Error:**
  ```text
  Value 'aws:s3:::cloudshop-assets-prem-20261222' at 'kmsKeyId' failed to satisfy constraint
  ```
- **Root Cause:** Passed an S3 resource string instead of a KMS key ID, ARN, or alias.
- **Fix:** Queried custom aliases to retrieve the CMK UUID:
  ```bash
  aws kms list-aliases \
    --profile cloudshop \
    --query "Aliases[?!starts_with(AliasName,'alias/aws/')].[AliasName,TargetKeyId]" \
    --output table
  ```
  Returned `alias/CloudShop-CMK` (`05a4b8d5-7d14-4ff0-bb63-6d0e1f767097`), then created the encrypted EFS filesystem successfully.

---

### 6. All 6 Subnets Created in `ap-southeast-2a` (Multi-AZ Fix)
- **Discovery:** Before creating the second EFS mount target, running `aws ec2 describe-subnets` revealed that **all six** subnets (`1A`/`1a` AND `1B`/`1b`) had been created in **`ap-southeast-2a`**.
  - EFS allows only **one mount target per AZ**, so the second mount target would fail with a conflict.
  - ALB and RDS Multi-AZ also require subnets in **at least two AZs**.
- **Root Cause:** AWS does not allow changing an existing subnet's Availability Zone in place.
- **Fix:**
  1. Verified zero ENIs and zero EFS mount targets existed in the three `1b`/`1B` subnets.
  2. Deleted the three `1b`/`1B` subnets (`Cloudshop-public-1B`, `Cloudshop-private-app-1b`, `Cloudshop-private-data-1b`).
  3. Recreated all three in **`ap-southeast-2b`** with identical CIDRs (`10.0.2.0/24`, `10.0.4.0/24`, `10.0.6.0/24`) and `Name` tags.
  4. Enabled `map-public-ip-on-launch` on `Cloudshop-public-1B` to match `Cloudshop-public-1A` (it had previously been `False`).
  5. Re-associated `Cloudshop-public-RT` and `Cloudshop-private-RT`.
  6. Created both EFS mount targets and confirmed both reached `available` across `ap-southeast-2a` and `ap-southeast-2b`.
