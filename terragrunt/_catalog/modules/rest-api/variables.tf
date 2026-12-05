variable "name" {
  description = "Name of the REST API"
  type        = string
}

variable "lambda_function_name" {
  description = "Name of the Lambda function the API proxies to"
  type        = string
}

variable "lambda_invoke_arn" {
  description = "Invoke ARN of the Lambda function"
  type        = string
}

variable "stage_name" {
  description = "Name of the deployment stage"
  type        = string
  default     = "live"
}

variable "throttling_rate_limit" {
  description = "Steady-state requests per second allowed on the stage; excess gets HTTP 429"
  type        = number

  validation {
    condition     = var.throttling_rate_limit > 0
    error_message = "throttling_rate_limit must be greater than 0"
  }
}

variable "throttling_burst_limit" {
  description = "Maximum concurrent burst of requests allowed on the stage"
  type        = number

  validation {
    condition     = var.throttling_burst_limit > 0
    error_message = "throttling_burst_limit must be greater than 0"
  }
}

variable "log_retention_days" {
  description = "Retention of the access log group, in days"
  type        = number
}
