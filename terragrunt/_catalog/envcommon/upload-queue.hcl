terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_catalog/modules/upload-queue"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

dependency "s3_images" {
  config_path = "${get_terragrunt_dir()}/../s3-images"

  mock_outputs = {
    s3_bucket_id = "mock-bucket-name"
  }

  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name        = "image-handler-uploads-${local.env.environment}"
  bucket_name = dependency.s3_images.outputs.s3_bucket_id
}
