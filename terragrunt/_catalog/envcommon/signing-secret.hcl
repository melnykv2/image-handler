terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/signing-secret"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

inputs = {
  name                    = "image-handler-signing-key-${local.env.environment}"
  recovery_window_in_days = local.env.secret_recovery_window_days
}
