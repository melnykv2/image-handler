# Runbook: DLQ not empty

**Alarm:** `image-handler-<env>-dlq-not-empty`: at least one message in `image-handler-uploads-<env>-dlq`.

## Symptom

- An upload event failed 5 times (`maxReceiveCount`) and was moved to the DLQ.
- The file is still in `uploads/`, and it's missing from `originals/` and DynamoDB.
- Unprocessed uploads expire from `uploads/` after one day, so **act within a day,** or the file is gone and only the message remains.

## Diagnosis

1. **Look at the message** (it's put back after the visibility timeout):
   ```bash
   Q=https://sqs.us-east-1.amazonaws.com/902655104785/image-handler-uploads-<env>-dlq
   aws sqs receive-message --queue-url "$Q" --visibility-timeout 0 --max-number-of-messages 1 \
     --query 'Messages[0].Body' --output text | jq .
   ```
   - `"Event": "s3:TestEvent"` → the message S3 sends when the notification is created. See *Known cause* below.
   - `Records[0].s3.object.key` → the upload that failed.
2. **Why did the processor fail?** Logs Insights, saved query `image-handler-<env>/errors`, or:
   ```bash
   aws logs tail /aws/lambda/image-handler-processor-<env> --since 1h --filter-pattern ERROR
   ```
3. **Which version is running?**
   ```bash
   aws lambda get-alias --function-name image-handler-processor-<env> --name live --query FunctionVersion
   ```
   A placeholder version (CodeSize of a few hundred bytes) explains failures on every message.

## Resolution

1. **Fix the cause first:** deploy a fixed processor, or fix permissions / configuration.
2. **Then move the messages back** to the main queue:
   ```bash
   aws sqs start-message-move-task \
     --source-arn arn:aws:sqs:us-east-1:902655104785:image-handler-uploads-<env>-dlq
   ```
   The processor is idempotent, so reprocessing an upload that already succeeded is safe.
3. **Messages that can't succeed** (the upload is gone, or it's a test event the old code couldn't handle) can be deleted after review with `aws sqs purge-queue --queue-url "$Q"`.
4. The alarm returns to `OK` once the DLQ is empty, within a minute.

## Known cause (happened in prod)

**What happened:**
1. The queue and its S3 notification were created before the real processor was deployed.
2. S3 sent its `s3:TestEvent`, and the placeholder processor failed on it 5 times.
3. The message landed in the DLQ, and the alarm fired as soon as monitoring was in place.

**Fix:** a redrive after the real code was deployed (the real processor ignores test events).

**Since 2026-12-10,** new functions start with the last tested release (ADR 0001), so this no longer happens after a rebuild.
