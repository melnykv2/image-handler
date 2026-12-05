terraform {
  source = "tfr:///terraform-aws-modules/s3-bucket/aws?version=5.18.0"
}

locals {
  env        = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  account_id = get_aws_account_id()
  bucket     = "image-handler-cf-logs-${local.env.environment}-${local.account_id}"
}

inputs = {
  bucket        = local.bucket
  force_destroy = local.env.force_destroy

  control_object_ownership = true
  object_ownership         = "BucketOwnerEnforced"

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
      id      = "expire-logs"
      enabled = true
      filter  = {}

      expiration = {
        days = local.env.cf_logs_expiration_days
      }
      abort_incomplete_multipart_upload_days = 1
    },
  ]

  attach_policy = true
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontLogDelivery"
        Effect    = "Allow"
        Principal = { Service = "delivery.logs.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "arn:aws:s3:::${local.bucket}/cloudfront/*"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
            "s3:x-amz-acl"      = "bucket-owner-full-control"
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:logs:us-east-1:${local.account_id}:delivery-source:image-handler-${local.env.environment}-cf-access"
          }
        }
      }
    ]
  })
}
