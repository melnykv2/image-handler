output "secret_name" {
  description = "Secret name, passed to the image-handler as SECRETS_MANAGER"
  value       = aws_secretsmanager_secret.this.name
}

output "secret_arn" {
  description = "Secret ARN, used in the image-handler's IAM policy"
  value       = aws_secretsmanager_secret.this.arn
}

output "secret_key_name" {
  description = "JSON field holding the key, passed to the image-handler as SECRET_KEY"
  value       = var.secret_key_name
}
