terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/lambda-release"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals

  # The folder name selects the function: release-processor -> lambda-processor
  lambda_unit = replace(basename(get_terragrunt_dir()), "release-", "lambda-")
}

dependency "lambda" {
  config_path = "${get_terragrunt_dir()}/../${local.lambda_unit}"

  mock_outputs = {
    lambda_function_name    = "mock-function"
    lambda_function_version = "1"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  function_name          = dependency.lambda.outputs.lambda_function_name
  initial_version        = dependency.lambda.outputs.lambda_function_version
  deployment_config_name = local.env.codedeploy_config
}
