# Module: `monitoring`

Monitoring for one environment.

- SNS topic with an email subscription (confirm the email after creating it).
- 14 alarms: Lambda error rate, throttles and p95 duration for each function, API Gateway 5XX for both APIs, CloudFront `5xxErrorRate` (metric in `us-east-1`), DLQ not empty, oldest upload too old. Each alarm description links its runbook in `docs/runbooks/`.
- A dashboard (CloudFront, API Gateway, Lambda, SQS/DLQ, DynamoDB, alarm status).
- Saved Logs Insights queries: errors, slowest invocations, cold starts, top transformations, slowest API requests, top paths, top upload clients.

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
| <a name="provider_aws.us_east_1"></a> [aws.us\_east\_1](#provider\_aws.us\_east\_1) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_cloudwatch_dashboard.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_dashboard) | resource |
| [aws_cloudwatch_metric_alarm.api_5xx](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.cloudfront_5xx_rate](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.dlq_not_empty](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.lambda_duration_p95](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.lambda_error_rate](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.lambda_throttles](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.queue_too_old](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_query_definition.cold_starts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.errors](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.slowest_api_requests](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.slowest_invocations](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.top_clients](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.top_paths](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_cloudwatch_query_definition.top_transformations](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_query_definition) | resource |
| [aws_sns_topic.alerts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_subscription.email](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_alert_email"></a> [alert\_email](#input\_alert\_email) | Email address that receives alarm notifications. | `string` | n/a | yes |
| <a name="input_distribution_id"></a> [distribution\_id](#input\_distribution\_id) | ID of the CloudFront distribution to watch. | `string` | n/a | yes |
| <a name="input_dlq_name"></a> [dlq\_name](#input\_dlq\_name) | Name of the dead-letter queue. | `string` | n/a | yes |
| <a name="input_error_rate_threshold_percent"></a> [error\_rate\_threshold\_percent](#input\_error\_rate\_threshold\_percent) | Alarm when this share of calls fails (Lambda) or of responses are 5XX (CloudFront). | `number` | `5` | no |
| <a name="input_functions"></a> [functions](#input\_functions) | Lambda functions to watch: key => { name, timeout\_seconds }. | <pre>map(object({<br/>    name            = string<br/>    timeout_seconds = number<br/>  }))</pre> | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Prefix for alarm and topic names, e.g. image-handler-dev. | `string` | n/a | yes |
| <a name="input_queue_max_age_seconds"></a> [queue\_max\_age\_seconds](#input\_queue\_max\_age\_seconds) | Alarm when the oldest message in the upload queue is older than this. | `number` | `600` | no |
| <a name="input_queue_name"></a> [queue\_name](#input\_queue\_name) | Name of the upload queue. | `string` | n/a | yes |
| <a name="input_rest_api_names"></a> [rest\_api\_names](#input\_rest\_api\_names) | Names of the REST APIs to watch for 5XX errors. | `list(string)` | n/a | yes |
| <a name="input_table_name"></a> [table\_name](#input\_table\_name) | Name of the DynamoDB metadata table. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alerts_topic_arn"></a> [alerts\_topic\_arn](#output\_alerts\_topic\_arn) | SNS topic that receives every alarm of this environment. |
| <a name="output_dashboard_url"></a> [dashboard\_url](#output\_dashboard\_url) | Link to the CloudWatch dashboard of this environment. |
<!-- END_TF_DOCS -->
