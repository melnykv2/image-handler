terraform {
  source = "tfr:///terraform-aws-modules/lambda/aws?version=8.13.3"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "s3_images" {
  config_path = "${get_terragrunt_dir()}/../s3-images"

  mock_outputs = {
    s3_bucket_id  = "mock-bucket"
    s3_bucket_arn = "arn:aws:s3:::mock-bucket"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "lambda_placeholders" {
  config_path = "${get_terragrunt_dir()}/../../../bootstrap/lambda-placeholders"

  mock_outputs = {
    current_packages = {
      "dev/upload-api"  = { bucket = "mock-bucket", key = "current/dev/upload-api.zip" }
      "prod/upload-api" = { bucket = "mock-bucket", key = "current/prod/upload-api.zip" }
    }
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  function_name = "image-handler-upload-api-${local.env.environment}"
  description   = "Returns presigned S3 POST URLs for uploading images into uploads/."

  handler       = "app.handler"
  runtime       = "python3.13"
  architectures = ["arm64"]
  memory_size   = 128
  timeout       = 10

  create_package          = false
  s3_existing_package     = dependency.lambda_placeholders.outputs.current_packages["${local.env.environment}/upload-api"]
  ignore_source_code_hash = true
  publish                 = true

  logging_log_format                = "JSON"
  cloudwatch_logs_retention_in_days = local.env.log_retention_days

  tracing_mode          = "Active"
  attach_tracing_policy = true

  reserved_concurrent_executions = local.env.upload_api_reserved_concurrency

  environment_variables = {
    BUCKET_NAME         = dependency.s3_images.outputs.s3_bucket_id
    UPLOADS_PREFIX      = "uploads/"
    MAX_UPLOAD_BYTES    = "10485760"
    URL_EXPIRES_SECONDS = "300"
  }

  attach_policy_statements = true
  policy_statements = {
    s3_sign_uploads = {
      effect    = "Allow"
      actions   = ["s3:PutObject"]
      resources = ["${dependency.s3_images.outputs.s3_bucket_arn}/uploads/*"]
    }
  }
}
