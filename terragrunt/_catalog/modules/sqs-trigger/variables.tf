variable "function_arn" {
  description = "ARN of the Lambda alias that processes the messages"
  type        = string
}

variable "queue_arn" {
  description = "ARN of the SQS queue to read from."
  type        = string
}

variable "maximum_concurrency" {
  description = "Maximum parallel invocations. Must not exceed the function's reserved concurrency."
  type        = number

  validation {
    condition     = var.maximum_concurrency >= 2
    error_message = "maximum_concurrency must be at least 2 (AWS minimum)."
  }
}
