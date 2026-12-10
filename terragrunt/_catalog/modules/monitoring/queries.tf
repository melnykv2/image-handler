# Saved Logs Insights queries. They appear in the console under CloudWatch > Logs Insights > Queries.

locals {
  lambda_log_groups = [for f in var.functions : "/aws/lambda/${f.name}"]
  image_function    = var.functions["image-handler"].name
  image_api_log     = "/aws/apigateway/${var.rest_api_names[0]}/access"
  upload_api_log    = "/aws/apigateway/${var.rest_api_names[1]}/access"
}

resource "aws_cloudwatch_query_definition" "errors" {
  name            = "${var.name}/errors"
  log_group_names = local.lambda_log_groups
  query_string    = <<-EOT
    fields @timestamp, @log, level, message
    | filter level in ["ERROR", "FATAL"] or @message like /Task timed out/
    | sort @timestamp desc
    | limit 100
  EOT
}

resource "aws_cloudwatch_query_definition" "slowest_invocations" {
  name            = "${var.name}/slowest-invocations"
  log_group_names = local.lambda_log_groups
  query_string    = <<-EOT
    filter type = "platform.report"
    | fields @timestamp, @log, record.requestId as requestId, record.metrics.durationMs as durationMs
    | sort durationMs desc
    | limit 20
  EOT
}

resource "aws_cloudwatch_query_definition" "cold_starts" {
  name            = "${var.name}/cold-starts"
  log_group_names = local.lambda_log_groups
  query_string    = <<-EOT
    filter type = "platform.report" and ispresent(record.metrics.initDurationMs)
    | stats count(*) as coldStarts, avg(record.metrics.initDurationMs) as avgInitMs, max(record.metrics.initDurationMs) as maxInitMs by @log
  EOT
}

resource "aws_cloudwatch_query_definition" "top_transformations" {
  name            = "${var.name}/top-transformations"
  log_group_names = ["/aws/lambda/${local.image_function}"]
  query_string    = <<-EOT
    filter message like /^Path: /
    | parse message "Path: *" as path
    | stats count(*) as requests by path
    | sort requests desc
    | limit 20
  EOT
}

resource "aws_cloudwatch_query_definition" "slowest_api_requests" {
  name            = "${var.name}/slowest-api-requests"
  log_group_names = [local.image_api_log, local.upload_api_log]
  query_string    = <<-EOT
    fields @timestamp, @log, path, status, latency * 1 as latencyMs
    | sort latencyMs desc
    | limit 20
  EOT
}

resource "aws_cloudwatch_query_definition" "top_paths" {
  name            = "${var.name}/top-paths"
  log_group_names = [local.image_api_log, local.upload_api_log]
  query_string    = <<-EOT
    stats count(*) as requests by path, status
    | sort requests desc
    | limit 20
  EOT
}

resource "aws_cloudwatch_query_definition" "top_clients" {
  name            = "${var.name}/top-upload-clients"
  log_group_names = [local.upload_api_log]
  query_string    = <<-EOT
    stats count(*) as requests by ip
    | sort requests desc
    | limit 20
  EOT
}
