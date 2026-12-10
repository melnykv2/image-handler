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
  apigw_throttling_rate_limit          = 50
  apigw_throttling_burst_limit         = 100
  cf_logs_expiration_days              = 90
  cf_domain                            = "img.vadymthebest.com"
  upload_api_reserved_concurrency      = 10
  upload_apigw_throttling_rate_limit   = 10
  upload_apigw_throttling_burst_limit  = 20
  codedeploy_config                    = "CodeDeployDefault.LambdaCanary10Percent5Minutes"
  alert_email                          = "melnykv123@gmail.com"
}
