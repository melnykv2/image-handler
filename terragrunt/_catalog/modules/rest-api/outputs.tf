data "aws_region" "current" {}

output "rest_api_id" {
  description = "ID of the REST API."
  value       = aws_api_gateway_rest_api.this.id
}

output "rest_api_name" {
  description = "Name of the REST API (the ApiName dimension of its CloudWatch metrics)."
  value       = aws_api_gateway_rest_api.this.name
}

output "stage_name" {
  description = "Name of the deployed stage (CloudFront uses it as the origin path)."
  value       = aws_api_gateway_stage.this.stage_name
}

output "invoke_url" {
  description = "Direct invoke URL of the stage (for testing; real traffic goes through CloudFront)."
  value       = aws_api_gateway_stage.this.invoke_url
}

output "origin_domain_name" {
  description = "Hostname CloudFront uses as the origin."
  value       = "${aws_api_gateway_rest_api.this.id}.execute-api.${data.aws_region.current.region}.amazonaws.com"
}

output "api_key_value" {
  description = "API key CloudFront sends as the x-api-key origin header."
  value       = aws_api_gateway_api_key.cloudfront.value
  sensitive   = true
}
