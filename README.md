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
export AWS_REGION="us-east-1"

# Databricks Account (MWS) Service Principal credentials
export DATABRICKS_CLIENT_ID="<your-service-principal-client-id>"
export DATABRICKS_CLIENT_SECRET="<your-service-principal-client-secret>"
```

### 2. Configure the Environment
Edit `environments/dev/terraform.tfvars` and replace the placeholder values:
* `databricks_account_id`: Your Databricks account UUID.
* `root_bucket_name`: A globally unique S3 bucket name.
* `subnets`: Non-overlapping CIDR blocks within your VPC CIDR (`10.0.0.0/16` by default) for each Availability Zone.
* *(Optional)* `create_vpc = false` and `vpc_id = "vpc-..."` if deploying into an existing VPC.

*(Optional)* To use remote state, uncomment and fill in `environments/dev/backend.tf` with your S3 state bucket and DynamoDB lock table.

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
`.github/workflows/terraform.yml` runs `fmt`, `validate`, and `plan` on pull requests to `main`, and `apply` on pushes to `main`. Configure these GitHub repository secrets:
* `AWS_ROLE_ARN`
* `DATABRICKS_CLIENT_ID`
* `DATABRICKS_CLIENT_SECRET`
