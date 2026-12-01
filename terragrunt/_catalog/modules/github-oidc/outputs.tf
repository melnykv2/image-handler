output "oidc_provider_arn" {
  description = "OIDC provider arn"
  value       = aws_iam_openid_connect_provider.this.arn
}
