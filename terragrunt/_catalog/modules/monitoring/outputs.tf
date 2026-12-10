output "alerts_topic_arn" {
  description = "SNS topic that receives every alarm of this environment."
  value       = aws_sns_topic.alerts.arn
}

output "dashboard_url" {
  description = "Link to the CloudWatch dashboard of this environment."
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards/dashboard/${aws_cloudwatch_dashboard.this.dashboard_name}"
}
