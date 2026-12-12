variable "resource_prefix" {
  description = "Prefix to apply in the names of AWS network resources"
  type        = string
}

variable "workspace" {
  description = "Databricks workspace name"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC in which to provision the workspace"
  type        = string
}

variable "subnets" {
  description = "List of subnet definitions per Availability Zone"
  type = list(object({
    main_subnet_cidr_block = string
    nat_subnet_cidr_block  = string
    availability_zone      = string
  }))
}

variable "single_nat_gateway" {
  description = "Whether to provision a single shared NAT Gateway instead of one per AZ"
  type        = bool
  default     = false
}

variable "external_security_groups_to_allow_ingress_from" {
  description = "List of security group IDs to allow SSH (2200) ingress from"
  type        = list(string)
  default     = []
}

variable "internal_security_groups_to_allow_egress_to" {
  description = "List of security group IDs to allow egress to within the VPC"
  type        = list(string)
  default     = []
}

variable "external_security_group_egress_ports" {
  description = "List of custom TCP egress ports to allow to 0.0.0.0/0"
  type        = list(number)
  default     = []
}

variable "vpc_endpoints" {
  description = "Map of VPC endpoints to create (s3, sts, kinesis-streams)"
  type        = map(bool)
  default = {
    s3              = false
    sts             = false
    kinesis-streams = false
  }
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default     = {}
}
