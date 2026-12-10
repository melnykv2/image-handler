# Runbook: Lambda slow (p95 near the timeout)

**Alarm:** `<function>-duration-p95`: the 95th percentile duration is above 80 % of the timeout for 10 minutes. The thresholds:

| Function | Timeout | Alarm threshold |
|---|---|---|
| image handler | 29 s | 23.2 s |
| upload API | 10 s | 8 s |
| processor | 30 s | 24 s |

## Symptom

Slow responses. Soon after, timeouts: `504` from API Gateway for images, and retries for the processor.

## Diagnosis

1. **Saved query** `image-handler-<env>/slowest-invocations`: which requests are slow? For the image handler, large originals or expensive transformations (big `fit-in` sizes, many filters) are the usual cause.
2. **Cold starts:** saved query `…/cold-starts` (`Init Duration`). Many cold starts after a release or a quiet period are normal and short (under 1 s).
3. **X-Ray:** is the time spent in the function, or waiting for S3 / Secrets Manager?
4. **Did memory change?** Less memory means less CPU:
   ```bash
   aws lambda get-function-configuration --function-name <function> --qualifier live --query MemorySize
   ```

## Resolution

| Cause | Fix |
|---|---|
| Huge originals | Uploads are limited to 10 MB. For existing large originals, re-upload smaller ones or set `SHARP_SIZE_LIMIT`. |
| A new release is slower | Roll back (see [Release stopped / rollback](release-stopped.md)). |
| Memory too low for the workload | Re-measure with Power Tuning (`terragrunt/tools/power-tuning`, ADR 0005), then change `memory_size` via PR. |
| Dependency slow (S3, Secrets Manager) | Check the AWS Health Dashboard. Usually temporary. |
