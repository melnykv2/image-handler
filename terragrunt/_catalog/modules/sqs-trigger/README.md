# Module: `sqs-trigger`

Event source mapping from the upload queue to the processor's `live` alias: batch size 10, `ReportBatchItemFailures`, and a maximum concurrency equal to the processor's reserved concurrency (so the queue never throttles the function).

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
| [aws_lambda_event_source_mapping.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_event_source_mapping) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_function_arn"></a> [function\_arn](#input\_function\_arn) | ARN of the Lambda alias that processes the messages | `string` | n/a | yes |
| <a name="input_maximum_concurrency"></a> [maximum\_concurrency](#input\_maximum\_concurrency) | Maximum parallel invocations. Must not exceed the function's reserved concurrency. | `number` | n/a | yes |
| <a name="input_queue_arn"></a> [queue\_arn](#input\_queue\_arn) | ARN of the SQS queue to read from. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_event_source_mapping_id"></a> [event\_source\_mapping\_id](#output\_event\_source\_mapping\_id) | ID of the event source mapping (the SQS trigger) |
<!-- END_TF_DOCS -->
