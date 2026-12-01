output "oidc_provider_arn" {
  description = "ARN of the GitHub Actions OIDC identity provider"
  value       = aws_iam_openid_connect_provider.this.arn
}

output "plan_role_arn" {
  description = "ARN of the IAM role GitHub Actions assumes for terragrunt plan."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "ARN of the IAM role GitHub Actions assumes for terragrunt apply (dev/prod environments)."
  value       = aws_iam_role.apply.arn
}
