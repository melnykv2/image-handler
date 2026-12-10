# One dashboard per environment. Each widget is a graph of one or more CloudWatch metrics.

locals {
  region = "us-east-1"

  # [namespace, metric, dimension name, dimension value, options]
  widgets = concat(
    [
      { title = "CloudFront: requests", region = "us-east-1", stat = "Sum", metrics = [
        ["AWS/CloudFront", "Requests", "DistributionId", var.distribution_id, "Region", "Global"],
      ] },
      { title = "CloudFront: error rates and cache hit rate (%)", region = "us-east-1", stat = "Average", metrics = [
        ["AWS/CloudFront", "4xxErrorRate", "DistributionId", var.distribution_id, "Region", "Global"],
        ["AWS/CloudFront", "5xxErrorRate", "DistributionId", var.distribution_id, "Region", "Global"],
        ["AWS/CloudFront", "CacheHitRate", "DistributionId", var.distribution_id, "Region", "Global"],
      ] },
    ],
    flatten([for api in var.rest_api_names : [
      { title = "API ${api}: requests and errors", region = local.region, stat = "Sum", metrics = [
        ["AWS/ApiGateway", "Count", "ApiName", api],
        ["AWS/ApiGateway", "4XXError", "ApiName", api],
        ["AWS/ApiGateway", "5XXError", "ApiName", api],
      ] },
      { title = "API ${api}: latency (ms)", region = local.region, stat = "p95", metrics = [
        ["AWS/ApiGateway", "Latency", "ApiName", api, { stat = "p50" }],
        ["AWS/ApiGateway", "Latency", "ApiName", api, { stat = "p95" }],
        ["AWS/ApiGateway", "Latency", "ApiName", api, { stat = "p99" }],
        ["AWS/ApiGateway", "IntegrationLatency", "ApiName", api, { stat = "p95" }],
      ] },
    ]]),
    flatten([for key, f in var.functions : [
      { title = "Lambda ${f.name}: calls", region = local.region, stat = "Sum", metrics = [
        ["AWS/Lambda", "Invocations", "FunctionName", f.name],
        ["AWS/Lambda", "Errors", "FunctionName", f.name],
        ["AWS/Lambda", "Throttles", "FunctionName", f.name],
        ["AWS/Lambda", "ConcurrentExecutions", "FunctionName", f.name, { stat = "Maximum" }],
      ] },
      { title = "Lambda ${f.name}: duration (ms)", region = local.region, stat = "p95", metrics = [
        ["AWS/Lambda", "Duration", "FunctionName", f.name, { stat = "p50" }],
        ["AWS/Lambda", "Duration", "FunctionName", f.name, { stat = "p95" }],
        ["AWS/Lambda", "Duration", "FunctionName", f.name, { stat = "p99" }],
      ] },
    ]]),
    [
      { title = "SQS: upload queue and DLQ (messages)", region = local.region, stat = "Maximum", metrics = [
        ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.queue_name],
        ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.dlq_name],
      ] },
      { title = "SQS: age of the oldest upload (s)", region = local.region, stat = "Maximum", metrics = [
        ["AWS/SQS", "ApproximateAgeOfOldestMessage", "QueueName", var.queue_name],
      ] },
      { title = "DynamoDB: throttled reads and writes", region = local.region, stat = "Sum", metrics = [
        ["AWS/DynamoDB", "ReadThrottleEvents", "TableName", var.table_name],
        ["AWS/DynamoDB", "WriteThrottleEvents", "TableName", var.table_name],
      ] },
    ],
  )
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = var.name

  dashboard_body = jsonencode({
    widgets = concat(
      [{
        type       = "alarm"
        x          = 0
        y          = 0
        width      = 24
        height     = 3
        properties = { title = "Alarms", alarms = local.alarm_arns }
      }],
      [for i, w in local.widgets : {
        type   = "metric"
        x      = (i % 2) * 12
        y      = 3 + floor(i / 2) * 6
        width  = 12
        height = 6
        properties = {
          title   = w.title
          region  = w.region
          stat    = w.stat
          period  = 300
          view    = "timeSeries"
          metrics = w.metrics
        }
      }],
    )
  })
}
