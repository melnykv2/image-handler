terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/cloudfront-image"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "rest_api" {
  config_path = "${get_terragrunt_dir()}/../rest-api"

  mock_outputs = {
    origin_domain_name = "mock123.execute-api.us-east-1.amazonaws.com"
    stage_name         = "live"
    api_key_value      = "mock-api-key"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "s3_cf_logs" {
  config_path = "${get_terragrunt_dir()}/../s3-cf-logs"

  mock_outputs = {
    s3_bucket_id = "mock-logs-bucket"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "acm" {
  config_path = "${get_terragrunt_dir()}/../../../bootstrap/acm"

  mock_outputs = {
    certificate_arn = "arn:aws:acm:us-east-1:111111111111:certificate/00000000-0000-0000-0000-000000000000"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                  = "image-handler-${local.env.environment}"
  aliases               = [local.env.cf_domain]
  acm_certificate_arn   = dependency.acm.outputs.certificate_arn
  origin_domain_name    = dependency.rest_api.outputs.origin_domain_name
  origin_path           = "/${dependency.rest_api.outputs.stage_name}"
  origin_api_key        = dependency.rest_api.outputs.api_key_value
  request_function_path = "${get_repo_root()}/application/image-handler/image-handler/cloudfront-function-handlers/apig-request-modifier.js"
  logs_bucket_name      = dependency.s3_cf_logs.outputs.s3_bucket_id
}
