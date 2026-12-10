variable "function_arn" {
  description = "ARN of the only Lambda function the tool may tune (its unqualified ARN)."
  type        = string
}

variable "power_values" {
  description = "Memory sizes (MB) the tool may test."
  type        = list(number)
  default     = [256, 512, 1024, 1536, 2048, 3008]
}
