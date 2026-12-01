variable "limit_amount" {
  description = "Monthly budget limit in USD"
  type        = number

  validation {
    condition     = var.limit_amount > 0
    error_message = "limit_amount must be greater than 0."
  }
}

variable "budget_name" {
  description = "budget name"
  type        = string
}

variable "notification_emails" {
  description = "emails to receive budget alerts"
  type        = list(string)
}
