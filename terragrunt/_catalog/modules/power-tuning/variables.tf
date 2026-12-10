variable "name" {
  description = "Name of the temporary copy of the function that gets measured."
  type        = string
}

variable "role_arn" {
  description = "Execution role of the original function (the copy needs the same S3 access)."
  type        = string
}

variable "package" {
  description = "Release package of the original function in S3: { bucket, key }."
  type = object({
    bucket = string
    key    = string
  })
}

variable "environment_variables" {
  description = "Environment variables for the copy (same as the original function)."
  type        = map(string)
}

variable "power_values" {
  description = "Memory sizes (MB) the tool tests."
  type        = list(number)
  default     = [256, 512, 1024, 1536, 2048, 3008]
}
