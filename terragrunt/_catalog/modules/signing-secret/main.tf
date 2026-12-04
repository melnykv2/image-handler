ephemeral "random_password" "signing_key" {
  length  = var.key_length
  special = false
}

resource "aws_secretsmanager_secret" "this" {
  name                    = var.name
  description             = "HMAC key used by the image-handler to validate signed image URLs"
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_version" "this" {
  secret_id = aws_secretsmanager_secret.this.id

  secret_string_wo = jsonencode({
    (var.secret_key_name) = ephemeral.random_password.signing_key.result
  })

  secret_string_wo_version = 1
}
