# Runbook: API Gateway 5XX

**Alarm:** `image-handler-<env>-api-5xx` (image API) or `image-handler-upload-<env>-api-5xx` (upload API): more than 5 server errors in 5 minutes.

## Symptom

Clients receive `500`, `502` or `504` from the API. For the image API, also visible through CloudFront.

## Diagnosis

1. **Access logs:** saved query `image-handler-<env>/slowest-api-requests`, or
   ```bash
   aws logs tail /aws/apigateway/image-handler-<env>/access --since 30m | grep -E '"status": ?"5'
   ```
   The upload API logs to `/aws/apigateway/image-handler-upload-<env>/access`. Execution logs (errors only) are in `API-Gateway-Execution-Logs_<api-id>/live`.
2. **The status code says where to look:**

   | Status | Meaning |
   |---|---|
   | `504` | the integration took longer than 29 s → [Lambda slow](lambda-slow.md) |
   | `502` | Lambda failed or returned an invalid response → [Lambda errors](lambda-errors.md) |
   | `500` with *"Invalid permissions on Lambda function"* in the execution log | API Gateway may not call the function or alias |
   | `429` | throttling, not 5XX. See [Lambda throttles](lambda-throttles.md). |
3. **Is the permission there?**
   ```bash
   aws lambda get-policy --function-name image-handler-<env> --qualifier live --query Policy --output text | jq '.Statement[].Condition'
   ```

## Resolution

- **Lambda errors or timeouts:** follow those runbooks.
- **Permission missing:** `terragrunt apply` in `environments/<env>/rest-api` (or `rest-api-upload`). The permission is part of that unit.

## Known cause (happened in dev and prod)

**What happened:**
1. The integration was switched from the function to the `live` alias.
2. For a few seconds, requests got `500` *"Invalid permissions on Lambda function"*: the integration already pointed at the alias, but the permission for the alias didn't exist yet.

**Fix:** none needed, it resolved itself.

**Lesson:** for changes like this, use *expand and contract*: add the new permission first, switch, then remove the old one. The module now creates the permission with `create_before_destroy`.
