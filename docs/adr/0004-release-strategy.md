# ADR 0004: Build once, deploy with CodeDeploy, roll back on alarms

- Status: accepted
- Date: 2026-12-11 (decision taken while building; recorded at the end)

## Context

Requirements:
- build the artifact once and promote it,
- deploy dev automatically and prod after manual approval,
- publish a new Lambda version and move a `live` alias with CodeDeploy (canary or linear),
- roll back automatically on alarms,
- run a smoke test through CloudFront.

## Decision

- **Build once per commit.** The `release` workflow builds `<package>-<commit-sha>.zip` once and uploads it to `releases/`. Dev and prod deploy the **same** S3 object. Nothing is rebuilt for prod.
- **Deploy per environment** (reusable `release-deploy.yml`):
  1. `update-function-code --publish` creates a new version.
  2. A CodeDeploy deployment with an AppSpec (current → target version) moves `live`.
  3. The smoke test requests a resized image through CloudFront and checks the status, `Content-Type` and dimensions.
  4. The zips are copied to `current/<env>/` (see ADR 0001).
- **Strategy:**
  - **dev: `LambdaAllAtOnce`.** Fast feedback; nobody depends on dev.
  - **prod: `LambdaCanary10Percent5Minutes`.** 10 % of the traffic tests the new version for 5 minutes before everyone gets it. Linear (10 % every minute) would take as long while exposing more users before an alarm can react.
- **Automatic rollback:** each function has a `<function>-live-errors` alarm (at least one error on the alias within a minute). It's attached to the deployment group with `DEPLOYMENT_STOP_ON_ALARM`. When it fires, CodeDeploy moves `live` back and the workflow fails.
- **Approval:** the prod job runs in the GitHub environment `prod` with a required reviewer. Concurrency groups `release-dev` and `release-prod` prevent overlapping deployments.

## Consequences

- **A rollback drill confirmed it:**
  1. A deliberately broken version was deployed.
  2. The alarm fired on the first errors.
  3. CodeDeploy stopped the deployment and moved `live` back **within 2 seconds**.
- **A prod release takes about 6–7 minutes,** mostly the 5-minute canary window.
- **"At least one error" is strict.** That's fine at this traffic level. With more traffic, an error rate would be better than an absolute count.
- **An alarm that's already in `ALARM` when a deployment starts stops it immediately,** even when the new version is the fix. Seen after rebuilding dev; fixed for rebuilds by ADR 0001. In general, check the alarm states before releasing (runbook *Release stopped*).
- **CodeDeploy for Lambda is free,** but it isn't available on the AWS Free plan (`SubscriptionRequiredException`). The account had to move to the paid plan (the credits stay).
- **Builds aren't byte-reproducible.** A full re-run for the same commit replaces the zips. A known limitation, listed in the README.
