# Runbook: Upload queue too old

**Alarm:** `image-handler-<env>-upload-queue-too-old`: the oldest message in `image-handler-uploads-<env>` has waited more than 10 minutes, for 5 minutes in a row.

## Symptom

Uploads aren't being processed, or are processed far behind. New images don't appear in `originals/`.

## Diagnosis

1. **Queue depth and age:**
   ```bash
   Q=https://sqs.us-east-1.amazonaws.com/902655104785/image-handler-uploads-<env>
   aws sqs get-queue-attributes --queue-url "$Q" --attribute-names All \
     --query 'Attributes.[ApproximateNumberOfMessages,ApproximateNumberOfMessagesNotVisible]'
   ```
2. **Is the trigger enabled?**
   ```bash
   aws lambda list-event-source-mappings --function-name image-handler-processor-<env>:live \
     --query 'EventSourceMappings[].[UUID,State,StateTransitionReason,LastProcessingResult]' --output text
   ```
   `Disabled`, or `PROBLEM: …` in `LastProcessingResult`, points to the trigger or its permissions.
3. **Is the function throttled or failing?** Check the alarms `…processor-<env>-throttles` and `…-error-rate`, and the dashboard's processor widgets.
4. **Was there a burst of uploads?** A large backlog with healthy processing just needs time. Processing is capped at the reserved concurrency (5 in dev, 10 in prod).

## Resolution

| Cause | Fix |
|---|---|
| Mapping disabled or in error | Fix the cause (usually IAM: the processor role needs `sqs:ReceiveMessage` / `DeleteMessage` / `ChangeMessageVisibility` / `GetQueueAttributes`), then `terragrunt apply` in `environments/<env>/processor-trigger`. |
| Processor errors | Follow [Lambda errors](lambda-errors.md). Messages are retried and, after 5 attempts, go to the DLQ. |
| Throttling / steady backlog | Raise `processor_reserved_concurrency` in `env.hcl` (it also sets the mapping's maximum concurrency) via PR. |
| One-off burst | Wait. The alarm clears when the age drops below 10 minutes. |
