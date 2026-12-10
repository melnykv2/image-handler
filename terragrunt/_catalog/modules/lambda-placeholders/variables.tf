variable "bucket_name" {
  description = "Artifacts bucket that stores the placeholder packages"
  type        = string
}

variable "environments" {
  description = "Environments that get a current/<env>/<package>.zip file"
  type        = list(string)
}
