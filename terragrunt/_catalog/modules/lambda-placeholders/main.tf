locals {
  placeholders = {
    python = "app.py"
    nodejs = "index.js"
  }

  packages = {
    image-handler = "nodejs"
    upload-api    = "python"
    processor     = "python"
  }

  current = merge([
    for env in var.environments : {
      for package, runtime in local.packages : "${env}/${package}" => runtime
    }
  ]...)
}

data "archive_file" "this" {
  for_each = local.placeholders

  type        = "zip"
  output_path = "${path.module}/${each.key}.zip"

  source {
    filename = each.value
    content  = file("${path.module}/files/${each.value}")
  }
}

resource "aws_s3_object" "this" {
  for_each = local.placeholders

  bucket      = var.bucket_name
  key         = "placeholders/${each.key}.zip"
  source      = data.archive_file.this[each.key].output_path
  source_hash = data.archive_file.this[each.key].output_base64sha256
}


# The package each function is created from. Starts as a placeholder; after that,
# the release workflow overwrites it with every release that passed in this environment.
# Terraform never updates it (ignore_changes = all), so CI owns the content.
resource "aws_s3_object" "current" {
  for_each = local.current

  bucket = var.bucket_name
  key    = "current/${each.key}.zip"
  source = data.archive_file.this[each.value].output_path

  lifecycle {
    ignore_changes = all
  }
}
