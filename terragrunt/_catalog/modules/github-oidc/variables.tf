variable "github_repo" {
  description = "GitHub repository allowed to assume the CI roles"
  type        = string

  validation {
    condition     = can(regex("^[^/]+/[^/]+$", var.github_repo))
    error_message = "github_repo must be in owner/repo format, e.g. melnykv2/image-handler"
  }
}

variable "state_bucket_name" {
  description = "Name of the S3 bucket holding Terraform state; the plan role gets read access and lock-file write access to it."
  type        = string
}
