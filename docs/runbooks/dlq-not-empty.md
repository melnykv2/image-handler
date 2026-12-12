# Runbook: DLQ not empty

**Symptom:** the alarm `image-handler-<env>-dlq-not-empty` fires. An upload failed 5 times, so the file is still in `uploads/` and missing from `originals/`. Leftovers are deleted after 1 day.

**Diagnosis:**
1. Read the message:
   ```bash
   aws sqs receive-message --queue-url https://sqs.us-east-1.amazonaws.com/902655104785/image-handler-uploads-<env>-dlq --visibility-timeout 0 --query 'Messages[0].Body' --output text
   ```
2. Check the processor's errors:
   ```bash
   aws logs tail /aws/lambda/image-handler-processor-<env> --since 1h --filter-pattern ERROR
   ```
   A placeholder version (a few hundred bytes) fails on every message.

**Resolution:**
1. Fix the cause.
2. Redrive the messages:
   ```bash
   aws sqs start-message-move-task --source-arn arn:aws:sqs:us-east-1:902655104785:image-handler-uploads-<env>-dlq
   ```
   Reprocessing is safe (the processor is idempotent).

*Seen:* S3's `s3:TestEvent` failed on the placeholder processor. Fixed by deploying the real code, then a redrive.
