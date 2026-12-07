output "alias_name" {
  description = "Name of the alias that receives traffic"
  value       = aws_lambda_alias.live.name
}

output "alias_arn" {
  description = "ARN of the live alias (used by the SQS trigger)."
  value       = aws_lambda_alias.live.arn
}

output "alias_invoke_arn" {
  description = "Invoke ARN of the live alias (used by API Gateway)."
  value       = aws_lambda_alias.live.invoke_arn
}

output "codedeploy_app_name" {
  description = "CodeDeploy application the pipeline deploys to."
  value       = aws_codedeploy_app.this.name
}

output "codedeploy_group_name" {
  description = "CodeDeploy deployment group the pipeline deploys to."
  value       = aws_codedeploy_deployment_group.live.deployment_group_name
}
