# Runbook: CloudFront 5xx error rate

**Alarm:** `image-handler-<env>-cloudfront-5xx-rate`: more than 5 % of CloudFront responses were `5xx` over 5 minutes. The metric lives in **us-east-1** (CloudFront metrics are global).

## Symptom

Visitors of `img[-dev].vadymthebest.com` receive `500`, `502`, `503` or `504` responses.

## Diagnosis

1. **Is the origin failing, or CloudFront itself?** Look at the dashboard: if the API's 5XX alarm fires too, the origin is the cause. Follow [API 5XX](api-5xx.md).
2. **If only CloudFront shows errors:**
   - **`502`** (CloudFront couldn't connect to the origin over TLS): has the origin domain changed (API recreated) while the distribution still points to the old one? `terragrunt plan` in `environments/<env>/cloudfront` shows it.
   - **`403` from the origin, passed on:** the `x-api-key` origin header doesn't match the API key (the key was recreated). Apply the `cloudfront` unit.
3. **CloudFront logs** (S3, `s3://image-handler-cf-logs-<env>-902655104785/cloudfront/`) show the status, edge result type (`Error`, `OriginError`) and the path of each request.
4. **Test directly:**
   ```bash
   curl -sI "https://img-dev.vadymthebest.com/fit-in/100x100/originals/<existing-key>"
   ```

## Resolution

| Cause | Fix |
|---|---|
| Origin errors | Fix the origin (other runbooks). Errors are cached for only 10 s, so recovery is visible almost immediately. **No invalidation is needed.** |
| Distribution out of sync with the API | `terragrunt apply` in `environments/<env>/cloudfront` (via PR). |
| AWS-side problem | Check the AWS Health Dashboard for CloudFront. |
