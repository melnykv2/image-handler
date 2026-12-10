output "alerts_topic_arn" {
  description = "SNS topic that receives every alarm of this environment."
  value       = aws_sns_topic.alerts.arn
}
