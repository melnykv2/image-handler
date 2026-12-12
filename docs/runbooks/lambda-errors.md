# Runbook: Lambda errors

**Symptom:** the alarm `<function>-error-rate` fires: more than 5 % of calls failed in 5 min.

**Diagnosis:**
1. Check whether a release or apply ran just before (the GitHub Actions history).
2. Read the errors:
   ```bash
   aws logs tail /aws/lambda/<function> --since 30m | grep -iE 'error|timed out'
   ```
   Or use the saved query `image-handler-<env>/errors`.

**Resolution:**
- **After a release:** roll back (see [Release stopped](release-stopped.md)).
- **After an infrastructure change:** revert the PR.
- **Timeouts:** see [Lambda slow](lambda-slow.md).
