# Runbook: Lambda throttles

**Alarm:** `<function>-throttles`: at least one invocation was rejected in 5 minutes because the function's **reserved concurrency** was used up.

## Symptom

| Function | What users see |
|---|---|
| image handler | `429`/`5xx` through CloudFront for some requests |
| upload API | `429` |
| processor | delayed processing (SQS retries) |

## Diagnosis

1. **Concurrency versus its limit:**
   ```bash
   F=image-handler-<env>
   aws lambda get-function-concurrency --function-name "$F"
   ```
   Compare with the dashboard widget *Lambda …: calls* (`ConcurrentExecutions`, `Throttles`).
2. **Real traffic or abuse?** Saved query `image-handler-<env>/top-paths` (image API) or `…/top-upload-clients` (upload API). Many unique URLs from one client means someone is generating variants. Prod requires signed URLs, so that shouldn't happen there.
3. **Slower code** also raises concurrency (concurrency ≈ requests per second × duration). Check p95 duration.

## Resolution

| Cause | Fix |
|---|---|
| Legitimate growth | Raise the reserved concurrency in `env.hcl` (`image_handler_reserved_concurrency`, `upload_api_reserved_concurrency`, `processor_reserved_concurrency`) via PR. Keep the API throttling in line, so the API rejects excess requests before they reach Lambda. |
| Abuse / one client | Lower that client's usage plan limits (upload API), or rely on signed URLs (image API). AWS WAF rate limiting is a possible future extra. |
| Slower code after a release | Roll back (see [Release stopped / rollback](release-stopped.md)). |
| Short spike | CloudFront caches successful responses, so repeated URLs don't reach Lambda. No action needed if it doesn't repeat. |
