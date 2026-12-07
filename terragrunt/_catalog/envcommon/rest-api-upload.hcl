terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/rest-api"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "lambda_upload_api" {
  config_path = "${get_terragrunt_dir()}/../lambda-upload-api"

  mock_outputs = {
    lambda_function_name       = "mock-function"
    lambda_function_invoke_arn = "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-1:111111111111:function:mock-function/invocations"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "release" {
  config_path = "${get_terragrunt_dir()}/../release-upload-api"

  mock_outputs = {
    alias_name       = "live"
    alias_invoke_arn = "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-1:111111111111:function:mock-function:live/invocations"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                   = "image-handler-upload-${local.env.environment}"
  http_method            = "POST"
  binary_media_types     = []
  api_key_name           = "image-handler-upload-${local.env.environment}-clients"
  lambda_function_name   = dependency.lambda_upload_api.outputs.lambda_function_name
  lambda_alias_name      = dependency.release.outputs.alias_name
  lambda_invoke_arn      = dependency.release.outputs.alias_invoke_arn
  throttling_rate_limit  = local.env.upload_apigw_throttling_rate_limit
  throttling_burst_limit = local.env.upload_apigw_throttling_burst_limit
  log_retention_days     = local.env.log_retention_days
}
