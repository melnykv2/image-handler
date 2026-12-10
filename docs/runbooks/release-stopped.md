# Runbook: Release stopped / rollback

**Triggers:**
- the alarm `<function>-live-errors` (at least one error on the `live` alias within a minute),
- or the release workflow failing at *"Waiter DeploymentSuccessful failed … Stopped"*.

## Symptom

- The release workflow fails at *Publish new versions and shift the traffic*.
- CodeDeploy shows the deployment as `Stopped`, with automatic rollback.

## Diagnosis

1. **Which deployment stopped, and why?**
   ```bash
   F=image-handler-processor-<env>
   aws deploy list-deployments --application-name "$F" --deployment-group-name live --max-items 3
   aws deploy get-deployment --deployment-id <id> \
     --query 'deploymentInfo.[status,errorInformation.message,rollbackInfo.rollbackMessage]'
   ```
2. **Did the new version cause the errors, or were they there before?** Compare the time the alarm switched to `ALARM` with the deployment's start time:
   ```bash
   aws cloudwatch describe-alarms --alarm-names "$F-live-errors" \
     --query 'MetricAlarms[0].[StateValue,StateUpdatedTimestamp]'
   ```
   - **Alarm fired after the deployment started:** the new version is bad. The rollback did its job.
   - **Alarm was already firing before:** the **old** version was failing, and the alarm blocked the fix.

## Resolution

- **The new version is bad:** nothing to undo, `live` is already back on the previous version. Fix the code and release again.
- **The alarm was already firing,** and the new version is the fix: move the alias forward by hand (*roll forward*). The release already published the new version:
  ```bash
  aws lambda update-alias --function-name "$F" --name live --function-version <new-version>
  ```
  When the alarm is back to `OK`, re-run the failed release job. The script sees `version N -> N` and skips the deployment, then the smoke test runs.
- **Manual rollback after a release** (a bad version passed the smoke test):
  ```bash
  aws lambda update-alias --function-name "$F" --name live --function-version <previous-version>
  ```
  Then copy the good release to `current/<env>/` (see the README, *Rollback*) and revert the commit.

## Known causes

| When | What happened |
|---|---|
| **Rollback drill (prod-like test in dev)** | A deliberately failing version was deployed. The alarm fired on the first errors, CodeDeploy stopped the deployment and moved `live` back in 2 s. |
| **First attempt of the drill** | Failed for a different reason: zsh expanded `$F:live` as a variable modifier, so the test hit the wrong function. **Lesson:** write `${F}:live` in zsh. |
| **After rebuilding dev (twice)** | The placeholder processor was failing on S3's test message, its alarm was firing, and the release stopped itself. **Fix:** roll forward by hand. Since 2026-12-10, functions start with the last tested release (ADR 0001), and this no longer happens. |
| **First deployment ever** | `SubscriptionRequiredException`: CodeDeploy isn't available on the AWS Free plan. The account was upgraded to the paid plan. |
