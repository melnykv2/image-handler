# Module: `upload-queue`

Upload pipeline wiring: SQS queue and DLQ (SSE enabled), a queue policy that lets only this bucket send messages, and the S3 event notification for `uploads/`.

Defaults: visibility timeout 180 s (6 × the processor timeout of 30 s), `maxReceiveCount` 5, DLQ retention 14 days.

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
| [aws_s3_bucket_notification.uploads](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification) | resource |
| [aws_sqs_queue.dlq](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue_policy.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.queue](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bucket_name"></a> [bucket\_name](#input\_bucket\_name) | Name of the S3 bucket whose uploads/ prefix sends events to the queue | `string` | n/a | yes |
| <a name="input_dlq_retention_seconds"></a> [dlq\_retention\_seconds](#input\_dlq\_retention\_seconds) | How long messages stay in the DLQ for investigation | `number` | `1209600` | no |
| <a name="input_max_receive_count"></a> [max\_receive\_count](#input\_max\_receive\_count) | Receives before a message is moved to the DLQ | `number` | `5` | no |
| <a name="input_name"></a> [name](#input\_name) | Base name for the queues; the DLQ gets a "-dlq" suffix | `string` | n/a | yes |
| <a name="input_uploads_prefix"></a> [uploads\_prefix](#input\_uploads\_prefix) | Only objects under this key prefix trigger a message | `string` | `"uploads/"` | no |
| <a name="input_visibility_timeout_seconds"></a> [visibility\_timeout\_seconds](#input\_visibility\_timeout\_seconds) | How long a received message stays hidden | `number` | `180` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_dlq_arn"></a> [dlq\_arn](#output\_dlq\_arn) | ARN of the DLQ |
| <a name="output_dlq_name"></a> [dlq\_name](#output\_dlq\_name) | Name of the DLQ |
| <a name="output_queue_arn"></a> [queue\_arn](#output\_queue\_arn) | ARN of the main upload-events queue |
| <a name="output_queue_name"></a> [queue\_name](#output\_queue\_name) | Name of the main queue |
| <a name="output_queue_url"></a> [queue\_url](#output\_queue\_url) | URL of the main queue |
<!-- END_TF_DOCS -->
