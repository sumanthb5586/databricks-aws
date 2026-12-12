variable "root_bucket_name" {
  description = "Name of the root S3 bucket for the Databricks workspace"
  type        = string
}

variable "force_destroy" {
  description = "Whether to allow destroying the S3 bucket even when it contains objects"
  type        = bool
  default     = false
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN for S3 bucket encryption (defaults to AES256)"
  type        = string
  default     = null
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default     = {}
}
