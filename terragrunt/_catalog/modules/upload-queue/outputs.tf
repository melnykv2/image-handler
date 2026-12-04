output "queue_arn" {
  description = "ARN of the main upload-events queue"
  value       = aws_sqs_queue.main.arn
}

output "queue_url" {
  description = "URL of the main queue"
  value       = aws_sqs_queue.main.url
}

output "queue_name" {
  description = "Name of the main queue"
  value       = aws_sqs_queue.main.name
}

output "dlq_arn" {
  description = "ARN of the DLQ"
  value       = aws_sqs_queue.dlq.arn
}

output "dlq_name" {
  description = "Name of the DLQ"
  value       = aws_sqs_queue.dlq.name
}
