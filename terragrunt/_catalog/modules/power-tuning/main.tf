# AWS Lambda Power Tuning, an open-source tool from the AWS Serverless Application Repository.
# It measures a function at several memory sizes. Version 4.4.0 cannot parse JSON-formatted logs,
# so it measures a temporary copy of the image handler that logs in plain text. Same code, same
# architecture, same role; the real functions are not touched. Destroy this unit after measuring.

resource "aws_lambda_function" "copy" {
  function_name = var.name
  description   = "Temporary copy of the image handler for Power Tuning. Safe to delete."
  role          = var.role_arn
  s3_bucket     = var.package.bucket
  s3_key        = var.package.key
  handler       = "index.handler"
  runtime       = "nodejs24.x"
  architectures = ["arm64"]
  memory_size   = 1024
  timeout       = 29

  environment {
    variables = var.environment_variables
  }

  logging_config {
    log_format = "Text"
  }
}

resource "aws_serverlessapplicationrepository_cloudformation_stack" "this" {
  name             = "lambda-power-tuning"
  application_id   = "arn:aws:serverlessrepo:us-east-1:451282441545:applications/aws-lambda-power-tuning"
  semantic_version = "4.4.0"
  capabilities     = ["CAPABILITY_IAM"]

  parameters = {
    PowerValues             = join(",", var.power_values)
    lambdaResource          = "${aws_lambda_function.copy.arn}*" # only the copy and its versions
    logGroupRetentionInDays = "7"
  }
}
