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

dependency "dynamodb_images" {
  config_path = "${get_terragrunt_dir()}/../dynamodb-images"

  mock_outputs = {
    dynamodb_table_id  = "mock-table"
    dynamodb_table_arn = "arn:aws:dynamodb:us-east-1:111111111111:table/mock-table"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "upload_queue" {
  config_path = "${get_terragrunt_dir()}/../upload-queue"

  mock_outputs = {
    queue_arn = "arn:aws:sqs:us-east-1:111111111111:mock-queue"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "lambda_placeholders" {
  config_path = "${get_terragrunt_dir()}/../../../bootstrap/lambda-placeholders"

  mock_outputs = {
    packages = {
      python = { bucket = "mock-bucket", key = "placeholders/python.zip" }
      nodejs = { bucket = "mock-bucket", key = "placeholders/nodejs.zip" }
    }
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  function_name = "image-handler-processor-${local.env.environment}"
  description   = "Validates objects in uploads/, moves valid images to originals/, records metadata in DynamoDB."

  handler       = "app.handler"
  runtime       = "python3.13"
  architectures = ["arm64"]
  memory_size   = 256
  timeout       = 30

  create_package          = false
  s3_existing_package     = dependency.lambda_placeholders.outputs.packages.python
  ignore_source_code_hash = true
  publish                 = true

  logging_log_format                = "JSON"
  cloudwatch_logs_retention_in_days = local.env.log_retention_days

  tracing_mode          = "Active"
  attach_tracing_policy = true

  reserved_concurrent_executions = local.env.processor_reserved_concurrency

  environment_variables = {
    BUCKET_NAME      = dependency.s3_images.outputs.s3_bucket_id
    TABLE_NAME       = dependency.dynamodb_images.outputs.dynamodb_table_id
    UPLOADS_PREFIX   = "uploads/"
    ORIGINALS_PREFIX = "originals/"
    MAX_UPLOAD_BYTES = "10485760"
  }

  attach_policy_statements = true
  policy_statements = {
    sqs_consume = {
      effect = "Allow"
      actions = [
        "sqs:ReceiveMessage",
        "sqs:DeleteMessage",
        "sqs:GetQueueAttributes",
        "sqs:ChangeMessageVisibility",
      ]
      resources = [dependency.upload_queue.outputs.queue_arn]
    }

    s3_read_delete_uploads = {
      effect    = "Allow"
      actions   = ["s3:GetObject", "s3:DeleteObject"]
      resources = ["${dependency.s3_images.outputs.s3_bucket_arn}/uploads/*"]
    }

    s3_write_originals = {
      effect    = "Allow"
      actions   = ["s3:PutObject"]
      resources = ["${dependency.s3_images.outputs.s3_bucket_arn}/originals/*"]
    }

    dynamodb_put_metadata = {
      effect    = "Allow"
      actions   = ["dynamodb:PutItem"]
      resources = [dependency.dynamodb_images.outputs.dynamodb_table_arn]
    }
    s3_list_uploads = {
      effect    = "Allow"
      actions   = ["s3:ListBucket"]
      resources = [dependency.s3_images.outputs.s3_bucket_arn]
      condition = {
        prefix_uploads = {
          test     = "StringLike"
          variable = "s3:prefix"
          values   = ["uploads/*"]
        }
      }
    }
  }

  event_source_mapping = {
    upload_queue = {
      event_source_arn        = dependency.upload_queue.outputs.queue_arn
      batch_size              = 10
      function_response_types = ["ReportBatchItemFailures"]

      scaling_config = {
        maximum_concurrency = local.env.processor_reserved_concurrency
      }
    }
  }
}
