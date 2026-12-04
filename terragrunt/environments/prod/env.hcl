locals {
  environment                          = "prod"
  force_destroy                        = false
  noncurrent_version_expiration_days   = 30
  dynamodb_pitr_enabled                = true
  dynamodb_deletion_protection_enabled = true
  log_retention_days                   = 30
  processor_reserved_concurrency       = 10
}
