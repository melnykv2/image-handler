output "packages" {
  description = "Placeholder package location per runtime, for the lambda module's s3_existing_pacakge input"
  value = {
    for runtime, object in aws_s3_object.this : runtime => {
      bucket = object.bucket
      key    = object.key
    }
  }
}

output "current_packages" {
  description = "Package each function is created from, by \"<env>/<package>\""
  value = {
    for name, object in aws_s3_object.current : name => {
      bucket = object.bucket
      key    = object.key
    }
  }
}
