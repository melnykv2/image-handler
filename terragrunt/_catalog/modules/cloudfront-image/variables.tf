variable "name" {
  description = "Name for the CloudFront function and policies"
  type        = string
}

variable "aliases" {
  description = "Custom domain names served by the distribution"
  type        = list(string)
}

variable "acm_certificate_arn" {
  description = "ARN of the validated ACM certificate"
  type        = string
}

variable "origin_domain_name" {
  description = "Hostname of the API Gateway origin"
  type        = string
}

variable "origin_path" {
  description = "Path prefix added to every origin request"
  type        = string
}

variable "origin_api_key" {
  description = "API key CloudFront sends to API Gateway in the x-api-key origin header"
  type        = string
  sensitive   = true
}

variable "request_function_path" {
  description = "Path to the upstream viewer-request function (apig-request-modifier.js)"
  type        = string
}

variable "logs_bucket_name" {
  description = "Name of the S3 bucket receiving CloudFront logs."
  type        = string
}

variable "price_class" {
  description = "CloudFront price class: which edge locations are used."
  type        = string
  default     = "PriceClass_100"

  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.price_class)
    error_message = "price_class must be PriceClass_100, PriceClass_200 or PriceClass_All."
  }
}
