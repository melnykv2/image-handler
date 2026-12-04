variable "name" {
  description = "Base name for the queues; the DLQ gets a \"-dlq\" suffix"
  type        = string
}

variable "bucket_name" {
  description = "Name of the S3 bucket whose uploads/ prefix sends events to the queue"
  type        = string
}

variable "uploads_prefix" {
  description = "Only objects under this key prefix trigger a message"
  type        = string
  default     = "uploads/"
}

variable "visibility_timeout_seconds" {
  description = "How long a received message stays hidden"
  type        = number
  default     = 180

  validation {
    condition     = var.visibility_timeout_seconds >= 0 && var.visibility_timeout_seconds <= 43200
    error_message = "visibility_timeout_seconds must be between 0 and 43200 (12 hours)"
  }
}

variable "max_receive_count" {
  description = "Receives before a message is moved to the DLQ"
  type        = number
  default     = 5

  validation {
    condition     = var.max_receive_count >= 1
    error_message = "max_receive_count must be at least 1"
  }
}

variable "dlq_retention_seconds" {
  description = "How long messages stay in the DLQ for investigation"
  type        = number
  default     = 1209600 # 14 days
}
