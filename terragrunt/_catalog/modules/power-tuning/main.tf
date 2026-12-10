resource "aws_serverlessapplicationrepository_cloudformation_stack" "this" {
  name             = "lambda-power-tuning"
  application_id   = "arn:aws:serverlessrepo:us-east-1:451282441545:applications/aws-lambda-power-tuning"
  semantic_version = "4.4.0"
  capabilities     = ["CAPABILITY_IAM"]

  parameters = {
    PowerValues             = join(",", var.power_values)
    lambdaResource          = "${var.function_arn}*"
    logGroupRetentionInDays = "7"
  }
}
