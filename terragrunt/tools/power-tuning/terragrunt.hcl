include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/power-tuning"
}

dependency "lambda_image_handler" {
  config_path = "../../environments/dev/lambda-image-handler"

  mock_outputs = {
    lambda_role_arn = "arn:aws:iam::111111111111:role/mock-role"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "s3_images" {
  config_path = "../../environments/dev/s3-images"

  mock_outputs = {
    s3_bucket_id = "mock-bucket"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name     = "image-handler-tuning"
  role_arn = dependency.lambda_image_handler.outputs.lambda_role_arn

  # The release currently running in dev and prod
  package = {
    bucket = "image-handler-artifacts-${get_aws_account_id()}"
    key    = "releases/image-handler-1d5eaa009a8ff8ee7faaefbe413257d8c56c3730.zip"
  }

  environment_variables = {
    SOURCE_BUCKETS          = dependency.s3_images.outputs.s3_bucket_id
    AUTO_WEBP               = "Yes"
    ENABLE_SIGNATURE        = "No"
    ENABLE_S3_OBJECT_LAMBDA = "No"
  }
}
