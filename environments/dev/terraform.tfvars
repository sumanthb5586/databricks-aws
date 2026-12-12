resource_prefix       = "dbx-dev"
workspace             = "dev-workspace"
databricks_account_id = "00000000-0000-0000-0000-000000000000" # Replace with your Databricks account UUID
aws_region            = "us-east-1"
vpc_id                = "vpc-xxxxxxxx"                # Replace with your VPC ID
root_bucket_name      = "dbx-dev-root-storage-bucket" # Must be globally unique

single_nat_gateway = true # Cost-saving for dev; set false in prod for HA
force_destroy      = true # Convenient for dev; set false in prod

subnets = [
  {
    main_subnet_cidr_block = "10.0.1.0/24"
    nat_subnet_cidr_block  = "10.0.101.0/28"
    availability_zone      = "us-east-1a"
  },
  {
    main_subnet_cidr_block = "10.0.2.0/24"
    nat_subnet_cidr_block  = "10.0.102.0/28"
    availability_zone      = "us-east-1b"
  }
]

vpc_endpoints = {
  s3              = true
  sts             = false
  kinesis-streams = false
}

default_tags = {
  Environment = "dev"
  ManagedBy   = "terraform"
}
