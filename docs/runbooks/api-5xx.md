# Runbook: API Gateway 5XX

**Symptom:** the alarm `image-handler[-upload]-<env>-api-5xx` fires: more than 5 server errors in 5 min.

**Diagnosis:**
1. Check the access log:
   ```bash
   aws logs tail /aws/apigateway/image-handler-<env>/access --since 30m | grep '"status":"5'
   ```
2. The status says where to look:
   - `504`: Lambda was too slow (29 s).
   - `502`: Lambda failed.
   - `500` *"Invalid permissions on Lambda function"*: the API may not call the alias.

**Resolution:**
- **Lambda errors or timeouts:** follow those runbooks.
- **Permission:** apply `rest-api` / `rest-api-upload`.

*Seen:* a few seconds of `500` while switching the integration to the `live` alias. The permission now uses `create_before_destroy`.
