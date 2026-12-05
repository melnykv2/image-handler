output "distribution_id" {
  description = "CloudFront distribution ID (for cache and Cloudwatch metrics)"
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "CloudFront distribution ARN."
  value       = aws_cloudfront_distribution.this.arn
}

output "distribution_domain_name" {
  description = "The dxxxx.cloudfront.net name: the CNAME target for the custom domain in DNS."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "aliases" {
  description = "Custom domain names served by the distribution."
  value       = aws_cloudfront_distribution.this.aliases
}

output "log_delivery_source_arn" {
  description = "ARN of the log delivery source (allowed to write into the logs bucket)."
  value       = aws_cloudwatch_log_delivery_source.cloudfront.arn
}
