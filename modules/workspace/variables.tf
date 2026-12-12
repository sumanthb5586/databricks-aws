variable "resource_prefix" {
  description = "Prefix to apply in the names of Databricks MWS resources"
  type        = string
}

variable "workspace" {
  description = "Databricks workspace name"
  type        = string
}

variable "add_deployment_name" {
  description = "Whether to set deployment_name to the workspace name"
  type        = bool
  default     = true
}

variable "databricks_account_id" {
  description = "Databricks account ID"
  type        = string
}

variable "aws_region" {
  description = "AWS region for the workspace"
  type        = string
}

variable "cross_account_role_arn" {
  description = "ARN of the cross-account IAM role"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "List of private compute subnet IDs"
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs"
  type        = list(string)
}

variable "root_bucket_name" {
  description = "Name of the root S3 bucket"
  type        = string
}

variable "iam_propagation_delay" {
  description = "Duration to wait for IAM role propagation before registering credentials"
  type        = string
  default     = "20s"
}
