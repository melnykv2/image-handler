locals {
  environment                          = "prod"
  force_destroy                        = false
  noncurrent_version_expiration_days   = 30
  dynamodb_pitr_enabled                = true
  dynamodb_deletion_protection_enabled = true
  log_retention_days                   = 30
  processor_reserved_concurrency       = 10
  image_handler_enable_signature       = "Yes"
  image_handler_reserved_concurrency   = 20
  secret_recovery_window_days          = 7
}
