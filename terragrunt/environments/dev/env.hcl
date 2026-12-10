locals {
  environment                          = "dev"
  force_destroy                        = true
  noncurrent_version_expiration_days   = 7
  dynamodb_pitr_enabled                = false
  dynamodb_deletion_protection_enabled = false
  log_retention_days                   = 7
  processor_reserved_concurrency       = 5
  image_handler_enable_signature       = "No"
  image_handler_reserved_concurrency   = 5
  secret_recovery_window_days          = 0
  apigw_throttling_rate_limit          = 10
  apigw_throttling_burst_limit         = 20
  cf_logs_expiration_days              = 30
  cf_domain                            = "img-dev.vadymthebest.com"
  upload_api_reserved_concurrency      = 5
  upload_apigw_throttling_rate_limit   = 2
  upload_apigw_throttling_burst_limit  = 5
  codedeploy_config                    = "CodeDeployDefault.LambdaAllAtOnce"
  alert_email                          = "melnykv123@gmail.com"
}
