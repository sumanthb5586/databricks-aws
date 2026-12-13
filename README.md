# Databricks AWS Workspace (Custom VPC)

Modular Terraform configuration to deploy an AWS Databricks workspace inside a customer-managed VPC, automated via GitHub Actions (`.github/workflows/terraform.yml`).

## Structure

```text
.
├── .github/workflows/
│   └── terraform.yml        # GitHub Actions CI/CD (fmt, validate, plan, apply, destroy)
├── modules/
│   ├── network/             # VPC, subnets, NAT Gateways, route tables, SG, VPC endpoints
│   ├── iam/                 # Cross-account IAM role & policy for Databricks compute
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

1. **AWS Account** with permissions to create IAM, S3, VPC, subnets, NAT Gateways, EIPs, and Security Groups.
2. **Databricks on AWS Account** (paid or 14-day free trial — *Databricks Free Edition does not support MWS custom-VPC provisioning*).
3. **GitHub Repository** with Actions enabled.

---

## Step-by-Step Setup (GitHub Actions)

### 1. Create the AWS OIDC Provider & IAM Role
GitHub Actions authenticates to AWS via OIDC (`sts:AssumeRoleWithWebIdentity`) with no static AWS keys.

```bash
# 1a. Create the GitHub OIDC identity provider (once per AWS account)
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 1c58a3a8518e8759bf075b76b750d4f2df264fcd

# 1b. Create the IAM role with a trust policy scoped to your GitHub repository
aws iam create-role \
  --role-name databricks-aws-github-oidc-role \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Principal": {
          "Federated": "arn:aws:iam::<AWS_ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
        },
        "Action": "sts:AssumeRoleWithWebIdentity",
        "Condition": {
          "StringEquals": {
            "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
          },
          "StringLike": {
            "token.actions.githubusercontent.com:sub": "repo:<GITHUB_OWNER>/<REPO_NAME>:*"
          }
        }
      }
    ]
  }'

# 1c. Attach permissions (AdministratorAccess or scoped policy for VPC/IAM/S3)
aws iam attach-role-policy \
  --role-name databricks-aws-github-oidc-role \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

> **Note:** If your GitHub account includes numeric owner/repo IDs in the OIDC `sub` claim (e.g., `repo:<owner>@<owner_id>/<repo>@<repo_id>:ref:refs/heads/main`), add that pattern to `token.actions.githubusercontent.com:sub` as well.

### 2. Create the S3 Remote State Bucket
Create the S3 bucket referenced in `environments/dev/backend.tf` (in `us-east-2`). Native S3 state locking (`use_lockfile = true`) is enabled and requires Terraform `>= 1.10`.

```bash
aws s3api create-bucket \
  --bucket <YOUR_STATE_BUCKET_NAME> \
  --region us-east-2 \
  --create-bucket-configuration LocationConstraint=us-east-2
```

### 3. Create a Databricks Account-Level Service Principal
1. Sign in to the **Databricks Account Console** (`https://accounts.cloud.databricks.com`).
2. Go to **User management → Service principals → Add service principal**.
3. Assign the **Account Admin** role to the service principal.
4. Generate an **OAuth secret** (with `all-apis` scope) and copy the **Client ID** and **Client Secret**.

### 4. Configure GitHub Repository Secrets
In **Settings → Secrets and variables → Actions → Repository secrets**, add:

| Secret | Value |
| :--- | :--- |
| `AWS_ROLE_ARN` | `arn:aws:iam::<AWS_ACCOUNT_ID>:role/databricks-aws-github-oidc-role` |
| `DATABRICKS_CLIENT_ID` | Service Principal Client ID |
| `DATABRICKS_CLIENT_SECRET` | Service Principal OAuth Secret |

### 5. Configure `environments/dev/terraform.tfvars` & `backend.tf`
Update `environments/dev/backend.tf` with your S3 state bucket name, and update `environments/dev/terraform.tfvars`:

#### Required Inputs
| Variable | Description | Where to Get It |
| :--- | :--- | :--- |
| `databricks_account_id` | Your Databricks Account UUID | Databricks Account Console (`accounts.cloud.databricks.com`) |
| `root_bucket_name` | Globally unique S3 bucket name for DBFS | Any unique lowercase name (e.g., `myorg-dbx-dev-root`) |

#### Pre-Configured Inputs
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

### 6. Run the Pipeline in GitHub Actions
`.github/workflows/terraform.yml` runs automatically and safely:
1. **Push or PR to `main`:** Runs `terraform fmt -check`, `init`, `validate`, and `plan` only (never auto-applies).
2. **Apply:** After reviewing the plan, go to **Actions → Terraform CI/CD → Run workflow**, select **`apply`**, and run.
3. **Destroy:** To tear down all resources and avoid ongoing AWS NAT Gateway charges, run **Actions → Terraform CI/CD → Run workflow** and select **`destroy`**.

---

## Local Execution (Optional)

```bash
export AWS_REGION="us-east-2"
export DATABRICKS_CLIENT_ID="<your-service-principal-client-id>"
export DATABRICKS_CLIENT_SECRET="<your-service-principal-client-secret>"

cd environments/dev
terraform init
terraform plan
terraform apply
```
