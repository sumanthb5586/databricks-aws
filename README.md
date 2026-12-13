# Databricks AWS Workspace (Custom VPC)

Modular Terraform configuration to deploy an AWS Databricks workspace inside a customer-managed VPC.

## Structure

```text
.
├── .github/workflows/
│   └── terraform.yml        # GitHub Actions CI/CD (fmt, validate, plan, apply)
├── modules/
│   ├── network/             # Subnets, NAT Gateways, route tables, SG, VPC endpoints
│   ├── iam/                 # Cross-account IAM role & policy
│   ├── storage/             # Root DBFS S3 bucket, versioning, encryption, public access block
│   └── workspace/           # Databricks MWS credentials, network, storage, workspace
└── environments/
    └── dev/                 # Dev environment deployment
        ├── main.tf
        ├── providers.tf
        ├── backend.tf
        ├── outputs.tf
        └── terraform.tfvars
```

## Prerequisites

1. **Terraform** `>= 1.1.2` installed.
2. **AWS CLI** configured with permissions to create IAM, S3, VPC subnets, NAT Gateways, EIPs, and Security Groups.
3. **AWS VPC**: By default (`create_vpc = true` in `environments/dev/terraform.tfvars`), Terraform creates a new VPC (`10.0.0.0/16`) and Internet Gateway. If you want to use an existing VPC instead, set `create_vpc = false` and provide `vpc_id`.
4. **Databricks Account** (Admin access) and a **Service Principal** (Client ID & Client Secret) for MWS authentication.

## Step-by-Step Deployment

### 1. Export Credentials
```bash
# AWS credentials (or use an AWS CLI profile)
export AWS_REGION="us-east-2"

# Databricks Account (MWS) Service Principal credentials
export DATABRICKS_CLIENT_ID="<your-service-principal-client-id>"
export DATABRICKS_CLIENT_SECRET="<your-service-principal-client-secret>"
```

### 2. Configure the Environment
Edit `environments/dev/terraform.tfvars`:

#### Required Inputs (Must Change)
| Variable | Description | Where to Get It |
| :--- | :--- | :--- |
| `databricks_account_id` | Your Databricks Account UUID | Databricks Account Console (`accounts.cloud.databricks.com`) |
| `root_bucket_name` | Globally unique S3 bucket name | Choose any unique lowercase name (e.g., `myorg-dbx-dev-root`) |

#### Pre-Configured Inputs (Have Working Defaults)
| Variable | Default | Notes |
| :--- | :--- | :--- |
| `resource_prefix` | `"dbx-dev"` | Prefix for all AWS resource names |
| `workspace` | `"dev-workspace"` | Databricks workspace name |
| `aws_region` | `"us-east-2"` | AWS region to deploy into |
| `create_vpc` | `true` | Set `false` + provide `vpc_id` if using an existing VPC |
| `vpc_cidr` | `"10.0.0.0/16"` | CIDR block for the new VPC |
| `subnets` | 2 AZs (`us-east-2a`, `us-east-2b`) | Private + NAT subnet CIDRs inside `vpc_cidr` |
| `single_nat_gateway` | `true` | `true` = 1 shared NAT (dev); `false` = 1 per AZ (prod HA) |
| `force_destroy` | `true` | `true` = easy cleanup (dev); `false` = protect data (prod) |
| `vpc_endpoints` | `s3 = true` | Optional `sts` and `kinesis-streams` endpoints |

*(Optional)* Remote state is configured in `environments/dev/backend.tf` using an S3 bucket with native S3 state locking (`use_lockfile = true`, requires Terraform `>= 1.10`).

### 3. Initialize, Plan, and Apply
```bash
cd environments/dev
terraform init
terraform plan
terraform apply
```

### 4. Adding More Environments (e.g., `staging`, `prod`)
```bash
cp -r environments/dev environments/prod
# Update environments/prod/terraform.tfvars (set single_nat_gateway = false, force_destroy = false)
# Update environments/prod/backend.tf with a separate state key
```

## CI/CD (GitHub Actions)
`.github/workflows/terraform.yml` runs `fmt`, `validate`, and `plan` on pull requests and pushes to `main`. `apply` and `destroy` only run when manually triggered via **Actions → Terraform CI/CD → Run workflow** (`workflow_dispatch`).

Configure these GitHub repository secrets:
* `AWS_ROLE_ARN` (IAM role with GitHub OIDC trust policy)
* `DATABRICKS_CLIENT_ID` (Account-level Service Principal with Account Admin role)
* `DATABRICKS_CLIENT_SECRET` (OAuth secret with `all-apis` scope)
