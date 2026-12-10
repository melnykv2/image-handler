terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/monitoring"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  e   = local.env.environment
}

dependency "upload_queue" {
  config_path = "${get_terragrunt_dir()}/../upload-queue"

  mock_outputs = {
    queue_name = "mock-queue"
    dlq_name   = "mock-dlq"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "cloudfront" {
  config_path = "${get_terragrunt_dir()}/../cloudfront"

  mock_outputs = {
    distribution_id = "EMOCKDISTRIBUTION"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "dynamodb_images" {
  config_path = "${get_terragrunt_dir()}/../dynamodb-images"

  mock_outputs = {
    dynamodb_table_id = "mock-table"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name            = "image-handler-${local.e}"
  alert_email     = local.env.alert_email
  queue_name      = dependency.upload_queue.outputs.queue_name
  dlq_name        = dependency.upload_queue.outputs.dlq_name
  distribution_id = dependency.cloudfront.outputs.distribution_id
  table_name      = dependency.dynamodb_images.outputs.dynamodb_table_id
  rest_api_names  = ["image-handler-${local.e}", "image-handler-upload-${local.e}"]

  # Timeouts as set in the lambda-*.hcl files: keep them in sync
  functions = {
    image-handler = { name = "image-handler-${local.e}", timeout_seconds = 29 }
    upload-api    = { name = "image-handler-upload-api-${local.e}", timeout_seconds = 10 }
    processor     = { name = "image-handler-processor-${local.e}", timeout_seconds = 30 }
  }
}
