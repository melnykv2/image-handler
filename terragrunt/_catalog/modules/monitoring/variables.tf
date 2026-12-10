variable "name" {
  description = "Prefix for alarm and topic names, e.g. image-handler-dev."
  type        = string
}

variable "alert_email" {
  description = "Email address that receives alarm notifications."
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}

variable "queue_name" {
  description = "Name of the upload queue."
  type        = string
}

variable "dlq_name" {
  description = "Name of the dead-letter queue."
  type        = string
}

variable "queue_max_age_seconds" {
  description = "Alarm when the oldest message in the upload queue is older than this."
  type        = number
  default     = 600
}

variable "functions" {
  description = "Lambda functions to watch: key => { name, timeout_seconds }."
  type = map(object({
    name            = string
    timeout_seconds = number
  }))
}

variable "rest_api_names" {
  description = "Names of the REST APIs to watch for 5XX errors."
  type        = list(string)
}

variable "distribution_id" {
  description = "ID of the CloudFront distribution to watch."
  type        = string
}

variable "error_rate_threshold_percent" {
  description = "Alarm when this share of calls fails (Lambda) or of responses are 5XX (CloudFront)."
  type        = number
  default     = 5
}

variable "table_name" {
  description = "Name of the DynamoDB metadata table."
  type        = string
}
