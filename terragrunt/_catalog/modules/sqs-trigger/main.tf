resource "aws_lambda_event_source_mapping" "this" {
  function_name           = var.function_arn
  event_source_arn        = var.queue_arn
  batch_size              = 10
  function_response_types = ["ReportBatchItemFailures"]

  scaling_config {
    maximum_concurrency = var.maximum_concurrency
  }
}
