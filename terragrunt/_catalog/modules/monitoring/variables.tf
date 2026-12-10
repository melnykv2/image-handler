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
