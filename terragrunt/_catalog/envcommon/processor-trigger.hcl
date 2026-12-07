terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/sqs-trigger"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "release" {
  config_path = "${get_terragrunt_dir()}/../release-processor"

  mock_outputs = {
    alias_arn = "arn:aws:lambda:us-east-1:111111111111:function:mock-function:live"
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

inputs = {
  function_arn        = dependency.release.outputs.alias_arn
  queue_arn           = dependency.upload_queue.outputs.queue_arn
  maximum_concurrency = local.env.processor_reserved_concurrency
}
