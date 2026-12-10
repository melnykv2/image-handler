include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/lambda-placeholders"
}

dependency "s3_artifacts" {
  config_path = "../s3-artifacts"

  mock_outputs = {
    s3_bucket_id = "mock-artifacts-bucket"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  bucket_name  = dependency.s3_artifacts.outputs.s3_bucket_id
  environments = ["dev", "prod"]
}
