output "bucket_id" {
  description = "Name/ID of the root S3 bucket"
  value       = aws_s3_bucket.root_storage_bucket.id
}

output "bucket_arn" {
  description = "ARN of the root S3 bucket"
  value       = aws_s3_bucket.root_storage_bucket.arn
}
