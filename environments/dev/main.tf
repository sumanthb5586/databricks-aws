# 1. Networking: VPC (optional), subnets, NAT gateway(s), security group, VPC endpoints
module "network" {
  source = "../../modules/network"

  resource_prefix    = var.resource_prefix
  workspace          = var.workspace
  create_vpc         = var.create_vpc
  vpc_cidr           = var.vpc_cidr
  vpc_id             = var.vpc_id
  subnets            = var.subnets
  single_nat_gateway = var.single_nat_gateway
  vpc_endpoints      = var.vpc_endpoints
  default_tags       = var.default_tags
}

# 2. IAM: Cross-account role for Databricks compute
module "iam" {
  source = "../../modules/iam"

  resource_prefix       = var.resource_prefix
  workspace             = var.workspace
  databricks_account_id = var.databricks_account_id
  default_tags          = var.default_tags
}

# 3. Storage: Root S3 bucket for DBFS and workspace data
module "storage" {
  source = "../../modules/storage"

  root_bucket_name = var.root_bucket_name
  force_destroy    = var.force_destroy
  default_tags     = var.default_tags
}

# 4. Workspace: Register MWS configs and create the Databricks workspace
module "workspace" {
  source = "../../modules/workspace"

  providers = {
    databricks = databricks.mws
  }

  resource_prefix        = var.resource_prefix
  workspace              = var.workspace
  databricks_account_id  = var.databricks_account_id
  aws_region             = var.aws_region
  cross_account_role_arn = module.iam.cross_account_role_arn
  vpc_id                 = module.network.vpc_id
  subnet_ids             = module.network.subnet_ids
  security_group_ids     = [module.network.security_group_id]
  root_bucket_name       = module.storage.bucket_id

  depends_on = [module.iam, module.storage]
}

variable "resource_prefix" {
  type = string
}

variable "workspace" {
  type = string
}

variable "databricks_account_id" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "create_vpc" {
  type    = bool
  default = true
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "vpc_id" {
  type    = string
  default = null
}

variable "root_bucket_name" {
  type = string
}

variable "subnets" {
  type = list(object({
    main_subnet_cidr_block = string
    nat_subnet_cidr_block  = string
    availability_zone      = string
  }))
}

variable "single_nat_gateway" {
  type    = bool
  default = true
}

variable "force_destroy" {
  type    = bool
  default = true
}

variable "vpc_endpoints" {
  type = map(bool)
  default = {
    s3              = true
    sts             = false
    kinesis-streams = false
  }
}

variable "default_tags" {
  type    = map(string)
  default = {}
}
