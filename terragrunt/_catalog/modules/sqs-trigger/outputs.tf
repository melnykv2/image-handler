output "event_source_mapping_id" {
  description = "ID of the event source mapping (the SQS trigger)"
  value       = aws_lambda_event_source_mapping.this.uuid
}
