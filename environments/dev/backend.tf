terraform {
  backend "s3" {
    bucket       = "sumsusbackend"
    key          = "databricks/dev/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}
