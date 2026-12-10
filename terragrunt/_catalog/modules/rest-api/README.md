# Module: `rest-api`

REST API (regional) with one `{proxy+}` resource and a Lambda proxy integration to a function alias.

- One method (`GET` for images, `POST` for uploads), API key required, usage plan.
- Binary media types (`*/*` for images) so images are returned as binary.
- Stage throttling, JSON access logs in CloudWatch, execution logs on errors, X-Ray tracing.
- Lambda permission scoped to the alias.

Used twice: the image API (behind CloudFront) and the upload API.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_api_gateway_api_key.cloudfront](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_api_key) | resource |
| [aws_api_gateway_deployment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_deployment) | resource |
| [aws_api_gateway_integration.proxy_get](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_integration) | resource |
| [aws_api_gateway_method.proxy_get](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_method) | resource |
| [aws_api_gateway_method_settings.all](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_method_settings) | resource |
| [aws_api_gateway_resource.proxy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_resource) | resource |
| [aws_api_gateway_rest_api.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_rest_api) | resource |
| [aws_api_gateway_stage.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_stage) | resource |
| [aws_api_gateway_usage_plan.cloudfront](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_usage_plan) | resource |
| [aws_api_gateway_usage_plan_key.cloudfront](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_usage_plan_key) | resource |
| [aws_cloudwatch_log_group.access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_group.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_lambda_permission.apigw](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_permission) | resource |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_key_name"></a> [api\_key\_name](#input\_api\_key\_name) | Name of the API key. Defaults to "<name>-cloudfront". | `string` | `null` | no |
| <a name="input_binary_media_types"></a> [binary\_media\_types](#input\_binary\_media\_types) | Content types API Gateway treats as binary ("*/*" for image responses, [] for JSON APIs). | `list(string)` | <pre>[<br/>  "*/*"<br/>]</pre> | no |
| <a name="input_http_method"></a> [http\_method](#input\_http\_method) | HTTP method allowed on the {proxy+} route. | `string` | `"GET"` | no |
| <a name="input_lambda_alias_name"></a> [lambda\_alias\_name](#input\_lambda\_alias\_name) | Alias API Gateway may invoke. Must match the alias in lambda\_invoke\_arn. | `string` | n/a | yes |
| <a name="input_lambda_function_name"></a> [lambda\_function\_name](#input\_lambda\_function\_name) | Name of the Lambda function the API proxies to | `string` | n/a | yes |
| <a name="input_lambda_invoke_arn"></a> [lambda\_invoke\_arn](#input\_lambda\_invoke\_arn) | Invoke ARN of the Lambda function | `string` | n/a | yes |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention of the access log group, in days | `number` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the REST API | `string` | n/a | yes |
| <a name="input_stage_name"></a> [stage\_name](#input\_stage\_name) | Name of the deployment stage | `string` | `"live"` | no |
| <a name="input_throttling_burst_limit"></a> [throttling\_burst\_limit](#input\_throttling\_burst\_limit) | Maximum concurrent burst of requests allowed on the stage | `number` | n/a | yes |
| <a name="input_throttling_rate_limit"></a> [throttling\_rate\_limit](#input\_throttling\_rate\_limit) | Steady-state requests per second allowed on the stage; excess gets HTTP 429 | `number` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_api_key_value"></a> [api\_key\_value](#output\_api\_key\_value) | API key CloudFront sends as the x-api-key origin header. |
| <a name="output_invoke_url"></a> [invoke\_url](#output\_invoke\_url) | Direct invoke URL of the stage (for testing; real traffic goes through CloudFront). |
| <a name="output_origin_domain_name"></a> [origin\_domain\_name](#output\_origin\_domain\_name) | Hostname CloudFront uses as the origin. |
| <a name="output_rest_api_id"></a> [rest\_api\_id](#output\_rest\_api\_id) | ID of the REST API. |
| <a name="output_rest_api_name"></a> [rest\_api\_name](#output\_rest\_api\_name) | Name of the REST API (the ApiName dimension of its CloudWatch metrics). |
| <a name="output_stage_name"></a> [stage\_name](#output\_stage\_name) | Name of the deployed stage (CloudFront uses it as the origin path). |
<!-- END_TF_DOCS -->
