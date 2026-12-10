# Module: `power-tuning`

Temporary measurement tool, applied from a laptop and destroyed afterwards: AWS Lambda Power Tuning (Serverless Application Repository, v4.4.0) plus a copy of the image handler that logs in plain text, because v4.4.0 cannot parse JSON logs. The results are in ADR 0005.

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
| [aws_lambda_function.copy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_function) | resource |
| [aws_serverlessapplicationrepository_cloudformation_stack.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/serverlessapplicationrepository_cloudformation_stack) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_environment_variables"></a> [environment\_variables](#input\_environment\_variables) | Environment variables for the copy (same as the original function). | `map(string)` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the temporary copy of the function that gets measured. | `string` | n/a | yes |
| <a name="input_package"></a> [package](#input\_package) | Release package of the original function in S3: { bucket, key }. | <pre>object({<br/>    bucket = string<br/>    key    = string<br/>  })</pre> | n/a | yes |
| <a name="input_power_values"></a> [power\_values](#input\_power\_values) | Memory sizes (MB) the tool tests. | `list(number)` | <pre>[<br/>  256,<br/>  512,<br/>  1024,<br/>  1536,<br/>  2048,<br/>  3008<br/>]</pre> | no |
| <a name="input_role_arn"></a> [role\_arn](#input\_role\_arn) | Execution role of the original function (the copy needs the same S3 access). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_function_arn"></a> [function\_arn](#output\_function\_arn) | ARN of the copy to pass as lambdaARN when starting a measurement. |
| <a name="output_state_machine_arn"></a> [state\_machine\_arn](#output\_state\_machine\_arn) | Start an execution of this state machine to run a measurement. |
<!-- END_TF_DOCS -->
