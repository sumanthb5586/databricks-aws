output "cross_account_role_arn" {
  description = "ARN of the cross-account IAM role"
  value       = aws_iam_role.cross_account_role.arn
}

output "cross_account_role_name" {
  description = "Name of the cross-account IAM role"
  value       = aws_iam_role.cross_account_role.name
}

output "cross_account_policy_id" {
  description = "ID of the cross-account IAM role policy"
  value       = aws_iam_role_policy.this.id
}
