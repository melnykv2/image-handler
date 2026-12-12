# Runbook: Release stopped / rollback

**Symptom:** the alarm `<function>-live-errors` fires, and the release fails with *"DeploymentSuccessful failed … Stopped"*.

**Diagnosis:** compare when the alarm switched to `ALARM` with when the deployment started:
```bash
aws cloudwatch describe-alarms --alarm-names <function>-live-errors --query 'MetricAlarms[0].[StateValue,StateUpdatedTimestamp]'
```
- **Alarm after the start:** the new version is bad, and CodeDeploy has already rolled back.
- **Alarm before the start:** the old version was failing, and the alarm blocked the fix.

**Resolution:**
- **Bad version:** fix the code and release again.
- **Blocked fix:** roll forward by hand, then re-run the failed job.
  ```bash
  aws lambda update-alias --function-name <function> --name live --function-version <new>
  ```
- **Manual rollback:** the same command with the previous version. Then copy the good zip to `current/<env>/`.

*Seen:* the rollback drill rolled back in 2 s. After dev rebuilds, the placeholder processor blocked its own fix (solved by ADR 0001).
