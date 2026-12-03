terraform {
  source = "tfr:///terraform-aws-modules/s3-bucket/aws?version=5.18.0"
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

inputs = {
  bucket        = "image-handler-images-${local.env.environment}-${get_aws_account_id()}"
  force_destroy = local.env.force_destroy

  control_object_ownership = true
  object_ownership         = "BucketOwnerEnforced"

  versioning = {
    enabled = true
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }

  attach_deny_insecure_transport_policy = true

  lifecycle_rule = [
    {
      id      = "expire-noncurrent-versions"
      enabled = true
      filter  = {}

      noncurrent_version_expiration = {
        days = local.env.noncurrent_version_expiration_days
      }
      abort_incomplete_multipart_upload_days = 1
    },
    {
      id      = "expire-abandoned-uploads"
      enabled = true
      filter  = { prefix = "uploads/" }

      expiration = {
        days = 1
      }
    },
  ]
}
