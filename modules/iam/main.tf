# Trust policy allowing Databricks' AWS account to assume this role
data "databricks_aws_assume_role_policy" "assume_cross_account_role" {
  external_id = var.databricks_account_id
}

# Cross-account IAM role used by Databricks to manage EC2 compute in your VPC
resource "aws_iam_role" "cross_account_role" {
  name               = "${var.resource_prefix}-${var.workspace}-crossaccount"
  assume_role_policy = data.databricks_aws_assume_role_policy.assume_cross_account_role.json
  tags               = var.default_tags
}

# Standard Databricks cross-account IAM permissions
data "databricks_aws_crossaccount_policy" "this" {}

resource "aws_iam_role_policy" "this" {
  name   = "${var.resource_prefix}-${var.workspace}-policy"
  role   = aws_iam_role.cross_account_role.id
  policy = data.databricks_aws_crossaccount_policy.this.json
}
