# Module: `lambda-placeholders`

Packages that Lambda functions are created from, in the artifacts bucket.

- `placeholders/python.zip`, `placeholders/nodejs.zip`: minimal handlers.
- `current/<env>/<package>.zip`: created once with placeholder content, then overwritten by the release workflow after every successful deployment and smoke test. Terraform ignores all later changes (`ignore_changes = all`).

Lambda units use `current/<env>/<package>.zip` with a fixed key, so Terraform never redeploys code, and a rebuilt environment starts with the last tested release (see ADR 0001).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10 |
| <a name="requirement_archive"></a> [archive](#requirement\_archive) | ~> 2.7 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_archive"></a> [archive](#provider\_archive) | ~> 2.7 |
| <a name="provider_aws"></a> [aws](#provider\_aws) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_s3_object.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_object) | resource |
| [aws_s3_object.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_object) | resource |
| [archive_file.this](https://registry.terraform.io/providers/hashicorp/archive/latest/docs/data-sources/file) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bucket_name"></a> [bucket\_name](#input\_bucket\_name) | Artifacts bucket that stores the placeholder packages | `string` | n/a | yes |
| <a name="input_environments"></a> [environments](#input\_environments) | Environments that get a current/<env>/<package>.zip file | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_current_packages"></a> [current\_packages](#output\_current\_packages) | Package each function is created from, by "<env>/<package>" |
| <a name="output_packages"></a> [packages](#output\_packages) | Placeholder package location per runtime, for the lambda module's s3\_existing\_pacakge input |
<!-- END_TF_DOCS -->
