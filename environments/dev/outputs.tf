output "databricks_host" {
  description = "Databricks workspace URL"
  value       = module.workspace.workspace_url
}

output "workspace_id" {
  description = "Databricks workspace ID"
  value       = module.workspace.workspace_id
}

output "subnet_ids" {
  description = "Private compute subnet IDs"
  value       = module.network.subnet_ids
}

output "root_bucket_id" {
  description = "Root S3 bucket ID"
  value       = module.storage.bucket_id
}
