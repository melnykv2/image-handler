# Module: `cloudfront-image`

CloudFront distribution in front of the image REST API.

- Own subdomain with the ACM certificate from `us-east-1`, HTTPS only (HTTP redirects), TLS 1.2+, HTTP/2 and HTTP/3, compression.
- A CloudFront Function (upstream `apig-request-modifier.js`) normalizes the `Accept` header and filters query strings, so the cache key only contains what changes the image.
- Cache policy: path + normalized `Accept` + query strings, no cookies. Origin request policy forwards query strings only.
- Response headers policy with security headers (HSTS, nosniff, frame options, referrer policy).
- Origin protection: CloudFront adds the API key as the `x-api-key` origin header; the API rejects requests without it (see ADR 0002).
- Standard logs (v2) delivered to S3, plus additional CloudFront metrics for the dashboard.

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
| [aws_cloudfront_cache_policy.images](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_cache_policy) | resource |
| [aws_cloudfront_distribution.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution) | resource |
| [aws_cloudfront_function.request](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_function) | resource |
| [aws_cloudfront_monitoring_subscription.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_monitoring_subscription) | resource |
| [aws_cloudfront_origin_request_policy.images](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_request_policy) | resource |
| [aws_cloudfront_response_headers_policy.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy) | resource |
| [aws_cloudwatch_log_delivery.cloudfront](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery) | resource |
| [aws_cloudwatch_log_delivery_destination.s3](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_destination) | resource |
| [aws_cloudwatch_log_delivery_source.cloudfront](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_source) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_acm_certificate_arn"></a> [acm\_certificate\_arn](#input\_acm\_certificate\_arn) | ARN of the validated ACM certificate | `string` | n/a | yes |
| <a name="input_aliases"></a> [aliases](#input\_aliases) | Custom domain names served by the distribution | `list(string)` | n/a | yes |
| <a name="input_logs_bucket_name"></a> [logs\_bucket\_name](#input\_logs\_bucket\_name) | Name of the S3 bucket receiving CloudFront logs. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name for the CloudFront function and policies | `string` | n/a | yes |
| <a name="input_origin_api_key"></a> [origin\_api\_key](#input\_origin\_api\_key) | API key CloudFront sends to API Gateway in the x-api-key origin header | `string` | n/a | yes |
| <a name="input_origin_domain_name"></a> [origin\_domain\_name](#input\_origin\_domain\_name) | Hostname of the API Gateway origin | `string` | n/a | yes |
| <a name="input_origin_path"></a> [origin\_path](#input\_origin\_path) | Path prefix added to every origin request | `string` | n/a | yes |
| <a name="input_price_class"></a> [price\_class](#input\_price\_class) | CloudFront price class: which edge locations are used. | `string` | `"PriceClass_100"` | no |
| <a name="input_request_function_path"></a> [request\_function\_path](#input\_request\_function\_path) | Path to the upstream viewer-request function (apig-request-modifier.js) | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_aliases"></a> [aliases](#output\_aliases) | Custom domain names served by the distribution. |
| <a name="output_distribution_arn"></a> [distribution\_arn](#output\_distribution\_arn) | CloudFront distribution ARN. |
| <a name="output_distribution_domain_name"></a> [distribution\_domain\_name](#output\_distribution\_domain\_name) | The dxxxx.cloudfront.net name: the CNAME target for the custom domain in DNS. |
| <a name="output_distribution_id"></a> [distribution\_id](#output\_distribution\_id) | CloudFront distribution ID (for cache and Cloudwatch metrics) |
| <a name="output_log_delivery_source_arn"></a> [log\_delivery\_source\_arn](#output\_log\_delivery\_source\_arn) | ARN of the log delivery source (allowed to write into the logs bucket). |
<!-- END_TF_DOCS -->
