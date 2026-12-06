include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "tfr:///terraform-aws-modules/s3-bucket/aws?version=5.18.0"
}

inputs = {
  bucket        = "image-handler-artifacts-${get_aws_account_id()}"
  force_destroy = false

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
        days = 30
      }
      abort_incomplete_multipart_upload_days = 1
    },
  ]
}
