output "cloudwatch_role_arn" {
  description = "IAM role API Gateway uses to write execution and access logs to Cloudwatch"
  value       = aws_iam_role.cloudwatch.arn
}
