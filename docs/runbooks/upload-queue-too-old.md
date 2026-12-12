# Runbook: Upload queue too old

**Symptom:** the alarm `image-handler-<env>-upload-queue-too-old` fires: the oldest upload has waited more than 10 min. New images don't appear in `originals/`.

**Diagnosis:**
1. Check the trigger: is it enabled, and what was its last result?
   ```bash
   aws lambda list-event-source-mappings --function-name image-handler-processor-<env>:live --query 'EventSourceMappings[].[State,LastProcessingResult]'
   ```
2. Check the processor's throttle and error alarms.

**Resolution:**
- **Trigger broken:** fix it (usually IAM), then apply `processor-trigger`.
- **Errors:** follow [Lambda errors](lambda-errors.md).
- **Steady backlog:** raise `processor_reserved_concurrency` in `env.hcl`.
