# Runbook: Lambda errors

**Alarm:** `<function>-error-rate`: more than 5 % of the function's invocations failed within 5 minutes. Functions: `image-handler-<env>`, `image-handler-upload-api-<env>`, `image-handler-processor-<env>`.

## Symptom

| Function | What users see |
|---|---|
| image handler | `5xx` responses through CloudFront |
| upload API | failing calls to `/upload` |
| processor | uploads not appearing (retries, then DLQ) |

## Diagnosis

1. **Did something change?** Check the latest release run in GitHub Actions and the CodeDeploy history:
   ```bash
   F=image-handler-<env>
   aws deploy list-deployments --application-name "$F" --deployment-group-name live --max-items 3
   aws lambda get-alias --function-name "$F" --name live
   ```
2. **The errors themselves:** saved query `image-handler-<env>/errors`, or
   ```bash
   aws logs tail /aws/lambda/$F --since 30m --format short | grep -iE '"level": ?"(ERROR|error)"|Task timed out|errorType'
   ```
3. **Typical causes:**
   - `AccessDenied` → an IAM change.
   - `NoSuchKey` → requests for images that don't exist. The image handler returns `404` for these; they only count as errors if the code throws.
   - `Task timed out` → see [Lambda slow](lambda-slow.md).
   - Errors in the upstream handler for one specific URL → a bad request pattern rather than an outage.
4. **X-Ray:** the trace map shows whether S3 or Secrets Manager calls fail.

## Resolution

- **Caused by a new release:** move `live` back to the previous version (see [Release stopped / rollback](release-stopped.md)), then fix and release again.
- **Caused by an infrastructure change:** revert the PR (the plan in the PR comment shows what changed).
- **Caused by bad input** (e.g. a corrupt original): remove or replace the object. Cached error responses expire after 10 seconds.
- **The alarm clears** when the error rate is below 5 % for a 5-minute period.
