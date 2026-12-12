# Module `signing-secret`

Secrets Manager secret with a random signing key, generated as an ephemeral value and written write-only, so it never appears in the state.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | ~> 3.7 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_secretsmanager_secret.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret) | resource |
| [aws_secretsmanager_secret_version.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_version) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_key_length"></a> [key\_length](#input\_key\_length) | Length of the generated key | `number` | `64` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of the Secrets Manager secret holding the URL-signing key | `string` | n/a | yes |
| <a name="input_recovery_window_in_days"></a> [recovery\_window\_in\_days](#input\_recovery\_window\_in\_days) | Days a deleted secret stays recoverable | `number` | n/a | yes |
| <a name="input_secret_key_name"></a> [secret\_key\_name](#input\_secret\_key\_name) | JSON field inside the secret that holds the key | `string` | `"signing-key"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_secret_arn"></a> [secret\_arn](#output\_secret\_arn) | Secret ARN, used in the image-handler's IAM policy |
| <a name="output_secret_key_name"></a> [secret\_key\_name](#output\_secret\_key\_name) | JSON field holding the key, passed to the image-handler as SECRET\_KEY |
| <a name="output_secret_name"></a> [secret\_name](#output\_secret\_name) | Secret name, passed to the image-handler as SECRETS\_MANAGER |
<!-- END_TF_DOCS -->
