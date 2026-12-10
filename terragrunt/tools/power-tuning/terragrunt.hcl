include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/power-tuning"
}

dependency "lambda_image_handler" {
  config_path = "../../environments/dev/lambda-image-handler"

  mock_outputs = {
    lambda_function_arn = "arn:aws:lambda:us-east-1:111111111111:function:mock-function"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  function_arn = dependency.lambda_image_handler.outputs.lambda_function_arn
}
