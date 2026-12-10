terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/monitoring"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "upload_queue" {
  config_path = "${get_terragrunt_dir()}/../upload-queue"

  mock_outputs = {
    queue_name = "mock-queue"
    dlq_name   = "mock-dlq"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name        = "image-handler-${local.env.environment}"
  alert_email = local.env.alert_email
  queue_name  = dependency.upload_queue.outputs.queue_name
  dlq_name    = dependency.upload_queue.outputs.dlq_name
}
