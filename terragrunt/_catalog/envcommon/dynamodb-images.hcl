terraform {
  source = "tfr:///terraform-aws-modules/dynamodb-table/aws?version=5.5.3"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

inputs = {
  name     = "image-handler-images-${local.env.environment}"
  hash_key = "image_key"

  attributes = [
    {
      name = "image_key"
      type = "S"
    }
  ]

  billing_mode                   = "PAY_PER_REQUEST"
  point_in_time_recovery_enabled = local.env.dynamodb_pitr_enabled
  deletion_protection_enabled    = local.env.dynamodb_deletion_protection_enabled
}
