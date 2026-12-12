# ADR 0001: CI owns the Lambda code

**Status:** accepted, 2026-12-07 (updated 2026-12-10)

**Context:** Terraform and CI could both deploy the Lambda code. If both did, they would overwrite each other.

**Decision:** CI deploys the code.
- The release runs `update-function-code --publish`, and CodeDeploy moves the `live` alias.
- Terraform creates each function from a **fixed key**, `current/<env>/<package>.zip`, with `ignore_source_code_hash`.
- The release overwrites that file after each successful smoke test.

**Consequences:**
- Canary releases and rollback in seconds, without Terraform.
- Terraform never redeploys code. A changing S3 key would make it upload the zip, so the key stays fixed.
- A rebuilt environment starts with the last tested release, not a placeholder.
- The running version isn't visible in Terraform; check the `live` alias.
