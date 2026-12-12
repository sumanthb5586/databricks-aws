module "network" {
  source = "../../modules/network"

  resource_prefix    = var.resource_prefix
  workspace          = var.workspace
  vpc_id             = var.vpc_id
  subnets            = var.subnets
  single_nat_gateway = var.single_nat_gateway
  vpc_endpoints      = var.vpc_endpoints
  default_tags       = var.default_tags
}

module "iam" {
  source = "../../modules/iam"

  resource_prefix       = var.resource_prefix
  workspace             = var.workspace
  databricks_account_id = var.databricks_account_id
  default_tags          = var.default_tags
}

module "storage" {
  source = "../../modules/storage"

  root_bucket_name = var.root_bucket_name
  force_destroy    = var.force_destroy
  default_tags     = var.default_tags
}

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
  vpc_id                 = var.vpc_id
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

variable "vpc_id" {
  type = string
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
