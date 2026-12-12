output "workspace_id" {
  description = "Databricks workspace ID"
  value       = databricks_mws_workspaces.this.workspace_id
}

output "workspace_url" {
  description = "Databricks workspace URL"
  value       = databricks_mws_workspaces.this.workspace_url
}

output "credentials_id" {
  description = "Databricks MWS credentials ID"
  value       = databricks_mws_credentials.this.credentials_id
}

output "network_id" {
  description = "Databricks MWS network ID"
  value       = databricks_mws_networks.this.network_id
}

output "storage_configuration_id" {
  description = "Databricks MWS storage configuration ID"
  value       = databricks_mws_storage_configurations.this.storage_configuration_id
}
