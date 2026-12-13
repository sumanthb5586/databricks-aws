# Root S3 bucket for Databricks DBFS, notebooks, jobs, and logs
resource "aws_s3_bucket" "root_storage_bucket" {
  bucket        = var.root_bucket_name
  force_destroy = var.force_destroy

  tags = merge(var.default_tags, {
    Name = var.root_bucket_name
  })
}

# Enable versioning to protect against accidental overwrites/deletes
resource "aws_s3_bucket_versioning" "root_storage_bucket" {
  bucket = aws_s3_bucket.root_storage_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Server-side encryption (AES256 by default, or customer-managed KMS key if provided)
resource "aws_s3_bucket_server_side_encryption_configuration" "root_storage_bucket" {
  bucket = aws_s3_bucket.root_storage_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn != null ? "aws:kms" : "AES256"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = var.kms_key_arn != null
  }
}

# Block all public access to the root bucket
resource "aws_s3_bucket_public_access_block" "root_storage_bucket" {
  bucket                  = aws_s3_bucket.root_storage_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Databricks-required bucket policy granting workspace access
data "databricks_aws_bucket_policy" "root_storage_bucket" {
  bucket = aws_s3_bucket.root_storage_bucket.bucket
}

resource "aws_s3_bucket_policy" "root_bucket_policy" {
  bucket = aws_s3_bucket.root_storage_bucket.id
  policy = data.databricks_aws_bucket_policy.root_storage_bucket.json

  depends_on = [aws_s3_bucket_public_access_block.root_storage_bucket]
}
