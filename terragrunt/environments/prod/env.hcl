locals {
  environment                          = "prod"
  force_destroy                        = false
  noncurrent_version_expiration_days   = 30
  dynamodb_pitr_enabled                = true
  dynamodb_deletion_protection_enabled = true
}
