# CloudShop Architecture Decision Record

## ADR-001 : VPC Design
- **Decision**: Regional VPC with 6 subnets across 2 AZs(public ,  private-app, private-data tiers) 
- **Context**: Need network isolation between tiers and multi-AZ resilience
- **Rationale**:  
- **GCP Equivalent**: GCP VPC is global;  AWS VPC is regional with AZ-specific subnets
- **SAA-C03 Exam Relevance**: Multi-AZ subnet design , route table configuration, NACLs vs security groups 
- **Alternatives Considered**: Single AZ (rejected : No HA) , fewer subnets(rejected: no tier isolation) 
- **Outcome** : 6-subnet design with NAT gateway for private outbound; VPC Gateway Endpoint for S3 cost optimization.

## ADR-002 : NAT Gateway
- **Decision** : Single NAT Gateway in one AZ for cost savings in non-production
- **Context** : NAT Gateway costs $0.045/hr + $0.045/GB data processed
- **GCP Equivalent** : Cloud NAT
- **SAA-C03 Exam Relevance** : NAT Gateway vs NAT Instance tradeoffs
- **Outcome** : Single NAT in public-1A; production would use one per AZ for full HA



## ADR-003: IAM Design
- **Decision** : Least-privilege roles per service tier; instance profiles for EC2
- **GCP Equivalent** : GCP Service Accounts; AWS IAM uses policy evaluation logic (explicit deny > explicit allow > implicit deny)
- **SAA-C03 Exam Relevance** : IAM policy evaluation, instance profiles, service-linked roles
- **Outcome** : Separate roles for EC2, Lambda; no long-term credentials on instances

## ADR-004 : KMS CMK
- **Decision** : Single CMK for all encryption (RDS, EBS, S3 , Secrets Manager)
- **Context** : Envelope encryption; data encrypted with data key, data key encrypted with CMK
- **GCP Equivalent** : CLoud KMS CMEK
- **Outcome** : Cloudshop-CMK used acroll all services

## ADR-005: Secrets Manager vs Parameter Store
- **Decision**: Secrets Manager for DB credentials; Parameter Store for config values
- **Context**: Secrets Manager supports automatic rotation; Parameter Store is cheaper for non-secret config
- **GCP Equivalent**: GCP Secret Manager
- **Outcome**: DB credentials in Secrets Manager 

## ADR-006: S3 Storage CLasses and Lifecycle
- **Decision**: Lifecycle policy transitioning assets through Standard -> Standard-IA -> Glacier -> Expiry
- **Context** : Static assets have diminishing access frequency over time
- **Rationale**: Cost optimization; pay less for infrequently accessed data
- **GCP Equivalent**: GCS Object Lifecycle Management
- **SAA-C03 Exam Relevance**: Domain 4 - Cost-Optimized Architectures; storage class selection
- **Alternatives Considered** : S3 intelligent-Tiering(Valid for unknown access patterns)

## ADR-007: EFS for Shared Storage
- **Decision**: EFS over EBS for shared storage across EC2 instances
- **Context**: Multiple EC2 instances in ASG need access to shared files
- **Rationale**: EFS is a managed NFS that can be mounted by multiple instances simultaneously; EBS is single-instance
- **GCP Equivalent**: GCP Filestore
- **SAA-C03 Exam Relevance**: Domain 2 - storage selection for multi-instance workloads
- **Alternatives Considered**: EBS (single-attach only), S3 (not a filesystem)


## ADR-008: RDS Multi-AZ vs Read Replica
- **Decision**: Single-AZ RDS for cost in lab; architecture supports Multi-AZ promotion
- **Context**: Multi-AZ = synchronous standby for HA; Read Replica = async copy for read scaling
- **GCP Equivalent**: Cloud SQL with HA and read replicas
- **SAA-C03 Exam Relevance**: RDS Multi-AZ for HA, Read Replicas for read scaling, not HA
- **Outcome**: db.t3.micro Single-AZ with CMK encryption and Secrets Manager credentials

## ADR-009: DynamoDB vs RDS for Sessions
- **Decision**: DynamoDB for session storage; RDS for transactional/relational data
- **Context**: Sessions need low-latency key-value access, TTL, and horizontal scale
- **GCP Equivalent**: Firestore or Bigtable for NoSQL; Cloud SQL for relational
- **SAA-C03 Exam Relevance**: DynamoDB use cases: session store, shopping cart, leaderboards
- **Outcome**: CloudShop-Sessions table with on-demand capacity and TTL

## ADR-010: Caching Strategy
- **Decision**: ElastiCache Redis with lazy loading for database query results
- **Context**: Lazy loading: read from cache, on miss read DB and populate cache
- **GCP Equivalent**: Memorystore for Redis
- **SAA-C03 Exam Relevance**: ElastiCache use cases, lazy loading vs write-through
- **Outcome**: Single-node Redis cluster in private-data subnets


## ADR-011: Auto Scaling Design
- **Decision**: Target tracking CPU > 60% with min=1, max=4, desired=2
- **Context**: Variable e-commerce traffic requires elastic compute
- **Rationale**: Target tracking is simpler than step scaling; CPU is a reliable proxy for web server load
- **GCP Equivalent**: Managed Instance Group (MIG) with autoscaling
- **SAA-C03 Exam Relevance**: Domain 2 - resilient architectures; scaling policy types
- **Alternatives Considered**: Step scaling (more complex), scheduled only (not responsive to spikes)

## ADR-012: Region Adaptation (`ap-southeast-2` vs `us-east-1`)
- **Decision**: Provision all regional resources in `ap-southeast-2` (Sydney) instead of the guide's default `us-east-1`
- **Context**: The AWS project is locked to its assigned Region (`ap-southeast-2`). S3 `create-bucket` calls failed with `IllegalLocationConstraintException` until explicit `--region` and `LocationConstraint` were supplied.
- **Outcome**: Standardized every CLI command, subnet (`ap-southeast-2a` / `ap-southeast-2b`), EFS mount target, and verification script on `ap-southeast-2`.

## ADR-013: Skipping S3 Transfer Acceleration
- **Decision**: Skip enabling S3 Transfer Acceleration on `cloudshop-assets-prem-20261222`
- **Context**: `aws s3api put-bucket-accelerate-configuration` returned `AccessDenied` under the managed AWS experience policy/plan while standard S3 operations succeeded.
- **Rationale**: Transfer Acceleration is an optional edge-upload speed optimization with extra per-GB charges and is not required for core CloudShop functionality.
- **Outcome**: Retained standard regional S3 uploads with KMS-only encryption enforcement and lifecycle transitions.
