variable "name" {
  description = "Name of the Secrets Manager secret holding the URL-signing key"
  type        = string
}

variable "secret_key_name" {
  description = "JSON field inside the secret that holds the key"
  type        = string
  default     = "signing-key"
}

variable "key_length" {
  description = "Length of the generated key"
  type        = number
  default     = 64

  validation {
    condition     = var.key_length >= 32
    error_message = "key_length must be at least 32 characters."
  }
}

variable "recovery_window_in_days" {
  description = "Days a deleted secret stays recoverable"
  type        = number

  validation {
    condition     = var.recovery_window_in_days == 0 || (var.recovery_window_in_days >= 7 && var.recovery_window_in_days <= 30)
    error_message = "recovery_window_in_days must be 0 or between 7 and 30."
  }
}
