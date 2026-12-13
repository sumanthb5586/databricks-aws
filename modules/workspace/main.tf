# Wait for IAM role/policy propagation before Databricks validates the cross-account role
resource "time_sleep" "wait_for_iam" {
  create_duration = var.iam_propagation_delay
}

# Register the AWS cross-account IAM role with Databricks
resource "databricks_mws_credentials" "this" {
  role_arn         = var.cross_account_role_arn
  credentials_name = "${var.resource_prefix}-${var.workspace}-creds"
  depends_on       = [time_sleep.wait_for_iam]
}

# Register the customer-managed VPC, subnets, and security group with Databricks
resource "databricks_mws_networks" "this" {
  account_id         = var.databricks_account_id
  network_name       = "${var.workspace}-network"
  security_group_ids = var.security_group_ids
  subnet_ids         = var.subnet_ids
  vpc_id             = var.vpc_id
}

# Register the root S3 bucket with Databricks
resource "databricks_mws_storage_configurations" "this" {
  account_id                 = var.databricks_account_id
  bucket_name                = var.root_bucket_name
  storage_configuration_name = "${var.resource_prefix}-${var.workspace}-storage"
}

# Provision the Databricks workspace tying together credentials, network, and storage
resource "databricks_mws_workspaces" "this" {
  account_id      = var.databricks_account_id
  aws_region      = var.aws_region
  workspace_name  = var.workspace
  deployment_name = var.add_deployment_name ? var.workspace : null

  credentials_id           = databricks_mws_credentials.this.credentials_id
  storage_configuration_id = databricks_mws_storage_configurations.this.storage_configuration_id
  network_id               = databricks_mws_networks.this.network_id
}
