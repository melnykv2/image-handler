# Runbook: CloudFront 5xx rate

**Symptom:** the alarm `image-handler-<env>-cloudfront-5xx-rate` fires (metric in us-east-1): more than 5 % of responses are `5xx`.

**Diagnosis:**
1. If the API 5XX alarm fires too, the origin is the cause: follow [API 5XX](api-5xx.md).
2. Otherwise, look at the CloudFront logs in `s3://image-handler-cf-logs-<env>-902655104785/cloudfront/` (status, `OriginError`). Is the origin domain or API key out of date?

**Resolution:**
- **Origin errors:** fix the origin. Errors are cached for only 10 s, so no invalidation is needed.
- **Distribution out of date:** apply the `cloudfront` unit.
