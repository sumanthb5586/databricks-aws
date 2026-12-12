output "security_group_id" {
  description = "ID of the security group created for the Databricks workspace"
  value       = aws_security_group.this.id
}

output "subnet_ids" {
  description = "IDs of the private compute subnets created for Databricks"
  value       = [for _, s in aws_subnet.databricks_subnets : s.id]
}

output "nat_subnet_ids" {
  description = "IDs of the public NAT subnets"
  value       = [for _, s in aws_subnet.databricks_nat_subnets : s.id]
}

output "nat_gateway_ids" {
  description = "IDs of the NAT Gateways"
  value       = [for _, n in aws_nat_gateway.databricks_nat_gateways : n.id]
}

output "main_route_table_ids" {
  description = "IDs of the main route tables for Databricks compute subnets"
  value       = [for _, r in aws_route_table.databricks_main_route_tables : r.id]
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = local.vpc_id
}
