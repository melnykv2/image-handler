output "certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = aws_acm_certificate.this.arn
}

output "validation_records" {
  description = "DNS records to create at the DNS provider to validate the certificate."
  value = {
    for o in aws_acm_certificate.this.domain_validation_options : o.domain_name => {
      name  = o.resource_record_name
      type  = o.resource_record_type
      value = o.resource_record_value
    }
  }
}

output "certificate_validation_arn" {
  description = "ARN of the ACM certificate validation"
  value       = aws_acm_certificate_validation.this.certificate_arn
}
