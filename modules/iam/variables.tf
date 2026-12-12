variable "resource_prefix" {
  description = "Prefix to apply in the names of IAM resources"
  type        = string
}

variable "workspace" {
  description = "Databricks workspace name"
  type        = string
}

variable "databricks_account_id" {
  description = "Databricks account ID"
  type        = string
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default     = {}
}
