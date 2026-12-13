# Databricks AWS Workspace (Custom VPC)

Deploys a Databricks workspace inside your own AWS VPC using Terraform and GitHub Actions (`.github/workflows/terraform.yml`).

## Repository Structure

```text
.
├── .github/workflows/terraform.yml   # CI/CD pipeline (plan on push, manual apply/destroy)
├── modules/
│   ├── network/                      # VPC, subnets, NAT Gateway, security group, S3 endpoint
│   ├── iam/                          # Cross-account IAM role for Databricks
│   ├── storage/                      # Root S3 bucket for DBFS
│   └── workspace/                    # Databricks workspace setup
└── environments/dev/                 # Dev environment config
    ├── main.tf
    ├── providers.tf
    ├── backend.tf
    ├── outputs.tf
    └── terraform.tfvars
```

## Before You Start

You need:
- An **AWS account** (with AWS CLI configured locally)
- A **Databricks on AWS account** (paid or 14-day trial — *Free Edition does not support AWS VPC workspaces*)
- A **GitHub repository** with Actions enabled

## AWS Resources Created (`us-east-2`)

With the default `environments/dev/terraform.tfvars` settings (`create_vpc = true`, 2 AZs, `single_nat_gateway = true`, `vpc_endpoints.s3 = true`), Terraform provisions:
- **Network (`modules/network`):** 1 VPC (`10.0.0.0/16`), 1 Internet Gateway, 1 Security Group, 2 private compute subnets, 2 public NAT subnets, 1 Elastic IP, 1 NAT Gateway, 4 route tables + associations, and 1 S3 Gateway VPC Endpoint.
- **IAM (`modules/iam`):** 1 cross-account IAM role and inline policy for Databricks EC2 compute.
- **Storage (`modules/storage`):** 1 root DBFS S3 bucket with versioning, AES256 encryption, public access block, and Databricks bucket policy.
- **Workspace (`modules/workspace`):** Registers MWS credentials, network, storage, and creates the Databricks workspace.

---

## Setup Steps

### Step 1: Create the AWS IAM Role for GitHub Actions
This lets GitHub Actions deploy to your AWS account securely without storing AWS access keys.

1. **Create the GitHub OIDC provider** (only needed once per AWS account):
```bash
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 1c58a3a8518e8759bf075b76b750d4f2df264fcd
```

2. **Create the IAM role** (replace `<AWS_ACCOUNT_ID>`, `<GITHUB_OWNER>`, `<OWNER_ID>`, `<REPO_NAME>`, and `<REPO_ID>` — or use `"repo:<GITHUB_OWNER>*<REPO_NAME>*:*"` to match both formats):
```bash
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
            "token.actions.githubusercontent.com:sub": [
              "repo:<GITHUB_OWNER>/<REPO_NAME>:*",
              "repo:<GITHUB_OWNER>@<OWNER_ID>/<REPO_NAME>@<REPO_ID>:*"
            ]
          }
        }
      }
    ]
  }'
```
*(To look up `<OWNER_ID>` and `<REPO_ID>`, open `https://api.github.com/repos/<GITHUB_OWNER>/<REPO_NAME>`.)*

3. **Attach permissions** to the role:
```bash
aws iam attach-role-policy \
  --role-name databricks-aws-github-oidc-role \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

4. **Copy the Role ARN** printed in step 2 (`arn:aws:iam::<AWS_ACCOUNT_ID>:role/databricks-aws-github-oidc-role`).

---

### Step 2: Create the S3 Bucket for Terraform State
Terraform stores its state file in S3 (`environments/dev/backend.tf`):

```bash
aws s3api create-bucket \
  --bucket <YOUR_STATE_BUCKET_NAME> \
  --region us-east-2 \
  --create-bucket-configuration LocationConstraint=us-east-2
```

---

### Step 3: Create a Databricks Service Principal
1. Log in to the **Databricks Account Console** (`https://accounts.cloud.databricks.com`).
2. Go to **User management → Service principals → Add service principal**.
3. Give it the **Account Admin** role.
4. Create an **OAuth secret** (with `all-apis` access) and save the **Client ID** and **Client Secret**.
5. Also copy your **Databricks Account ID** from the top-right profile menu.

---

### Step 4: Add Secrets to GitHub
In your GitHub repo, go to **Settings → Secrets and variables → Actions → New repository secret** and add these 3 secrets:

| Secret Name | What to Paste |
| :--- | :--- |
| `AWS_ROLE_ARN` | `arn:aws:iam::<AWS_ACCOUNT_ID>:role/databricks-aws-github-oidc-role` |
| `DATABRICKS_CLIENT_ID` | Client ID from Step 3 |
| `DATABRICKS_CLIENT_SECRET` | OAuth Secret from Step 3 |

---

### Step 5: Update Your Config Files
1. **`environments/dev/backend.tf`**: Set `bucket` to your S3 state bucket from Step 2.
2. **`environments/dev/terraform.tfvars`**: Update these two values:
   - `databricks_account_id`: Your Databricks Account ID from Step 3
   - `root_bucket_name`: A unique lowercase S3 bucket name for Databricks DBFS (e.g., `myorg-dbx-dev-root`)

---

### Step 6: Run the Pipeline in GitHub Actions
1. **Plan (Automatic):** Push your changes to `main`. GitHub Actions automatically runs `fmt`, `init`, `validate`, and `plan` (it will **not** create resources yet).
2. **Apply (Manual):** Once the plan looks good, go to **Actions → Terraform CI/CD → Run workflow**, choose **`apply`**, and click **Run workflow**.
3. **Destroy (Cleanup):** When you're done testing, run **Run workflow** with **`destroy`** to delete all AWS resources and avoid ongoing charges.
