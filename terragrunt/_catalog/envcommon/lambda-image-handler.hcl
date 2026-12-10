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

dependency "signing_secret" {
  config_path = "${get_terragrunt_dir()}/../signing-secret"

  mock_outputs = {
    secret_name     = "mock-secret"
    secret_arn      = "arn:aws:secretsmanager:us-east-1:111111111111:secret:mock-secret-AbCdEf"
    secret_key_name = "signing-key"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "lambda_placeholders" {
  config_path = "${get_terragrunt_dir()}/../../../bootstrap/lambda-placeholders"

  mock_outputs = {
    current_packages = {
      "dev/image-handler"  = { bucket = "mock-bucket", key = "current/dev/image-handler.zip" }
      "prod/image-handler" = { bucket = "mock-bucket", key = "current/prod/image-handler.zip" }
    }
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  function_name = "image-handler-${local.env.environment}"
  description   = "Dynamic image transformation behind API Gateway"

  handler       = "index.handler"
  runtime       = "nodejs24.x"
  architectures = ["arm64"]
  memory_size   = 1024
  timeout       = 29

  create_package          = false
  s3_existing_package     = dependency.lambda_placeholders.outputs.current_packages["${local.env.environment}/image-handler"]
  ignore_source_code_hash = true
  publish                 = true

  logging_log_format                = "JSON"
  cloudwatch_logs_retention_in_days = local.env.log_retention_days

  tracing_mode          = "Active"
  attach_tracing_policy = true

  reserved_concurrent_executions = local.env.image_handler_reserved_concurrency

  environment_variables = {
    SOURCE_BUCKETS                = dependency.s3_images.outputs.s3_bucket_id
    AUTO_WEBP                     = "Yes"
    CORS_ENABLED                  = "Yes"
    CORS_ORIGIN                   = "*"
    ENABLE_SIGNATURE              = local.env.image_handler_enable_signature
    SECRETS_MANAGER               = dependency.signing_secret.outputs.secret_name
    SECRET_KEY                    = dependency.signing_secret.outputs.secret_key_name
    ENABLE_DEFAULT_FALLBACK_IMAGE = "No"
    SHARP_SIZE_LIMIT              = ""
    ENABLE_S3_OBJECT_LAMBDA       = "No"
  }

  attach_policy_statements = true
  policy_statements = {
    s3_read_originals = {
      effect    = "Allow"
      actions   = ["s3:GetObject"]
      resources = ["${dependency.s3_images.outputs.s3_bucket_arn}/originals/*"]
    }

    s3_list_originals = {
      effect    = "Allow"
      actions   = ["s3:ListBucket"]
      resources = [dependency.s3_images.outputs.s3_bucket_arn]
      condition = {
        prefix_originals = {
          test     = "StringLike"
          variable = "s3:prefix"
          values   = ["originals/*"]
        }
      }
    }

    read_signing_secret = {
      effect    = "Allow"
      actions   = ["secretsmanager:GetSecretValue"]
      resources = [dependency.signing_secret.outputs.secret_arn]
    }
  }
}
