# Module: `lambda-release`

Release plumbing for one Lambda function.

- `live` alias. Terraform creates it and then ignores its version: CodeDeploy moves it.
- CodeDeploy application and deployment group (`CodeDeployDefault.LambdaAllAtOnce` in dev, `LambdaCanary10Percent5Minutes` in prod).
- Alarm `<function>-live-errors` (any error on the alias within a minute). During a deployment it stops the deployment and rolls back automatically.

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
| [aws_cloudwatch_metric_alarm.errors](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_codedeploy_app.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/codedeploy_app) | resource |
| [aws_codedeploy_deployment_group.live](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/codedeploy_deployment_group) | resource |
| [aws_iam_role.codedeploy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.codedeploy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_lambda_alias.live](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_alias) | resource |
| [aws_iam_policy_document.assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployment_config_name"></a> [deployment\_config\_name](#input\_deployment\_config\_name) | CodeDeploy rollout strategy, e.g. CodeDeployDefault.LambdaCanary10Percent5Minutes. | `string` | n/a | yes |
| <a name="input_function_name"></a> [function\_name](#input\_function\_name) | Name of the Lambda function to release | `string` | n/a | yes |
| <a name="input_initial_version"></a> [initial\_version](#input\_initial\_version) | Version the alias points to when it is created. Later changes are made by CodeDeploy | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alias_arn"></a> [alias\_arn](#output\_alias\_arn) | ARN of the live alias (used by the SQS trigger). |
| <a name="output_alias_invoke_arn"></a> [alias\_invoke\_arn](#output\_alias\_invoke\_arn) | Invoke ARN of the live alias (used by API Gateway). |
| <a name="output_alias_name"></a> [alias\_name](#output\_alias\_name) | Name of the alias that receives traffic |
| <a name="output_codedeploy_app_name"></a> [codedeploy\_app\_name](#output\_codedeploy\_app\_name) | CodeDeploy application the pipeline deploys to. |
| <a name="output_codedeploy_group_name"></a> [codedeploy\_group\_name](#output\_codedeploy\_group\_name) | CodeDeploy deployment group the pipeline deploys to. |
<!-- END_TF_DOCS -->
