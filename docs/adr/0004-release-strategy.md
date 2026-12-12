# ADR 0004: Build once, deploy with CodeDeploy, roll back on alarms

**Status:** accepted

**Decision:**
- **Build once** per commit (`releases/<package>-<sha>.zip`). dev and prod deploy the same object.
- **dev:** `LambdaAllAtOnce`, automatic.
- **prod:** `LambdaCanary10Percent5Minutes`, after approval in the `prod` GitHub environment.
- **Rollback:** each function's `live-errors` alarm (≥ 1 error per minute) stops the deployment, and CodeDeploy moves `live` back.
- **Smoke test** through CloudFront after each deployment.

**Consequences:**
- A drill confirmed rollback within 2 s.
- A prod release takes about 6–7 min.
- An alarm that is already firing blocks every deployment, including the fix. Check alarm states first.
- CodeDeploy needs the paid AWS plan (not the Free plan).
