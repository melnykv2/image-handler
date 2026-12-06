locals {
  placeholders = {
    python = "app.py"
    nodejs = "index.js"
  }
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
