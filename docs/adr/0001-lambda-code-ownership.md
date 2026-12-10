# ADR 0001: CI owns the Lambda code, Terraform owns everything else

- Status: accepted
- Date: 2026-12-07, updated 2026-12-10

## Context

Each Lambda function has two parts that change at different speeds:
- its **configuration** (memory, IAM role, triggers) changes rarely,
- its **code** changes often.

Both Terraform and the CI pipeline are able to deploy the code. If both did, they would overwrite each other.

## Options

1. **Terraform deploys the code:** every new build triggers a `terragrunt apply`.
2. **CI deploys the code:** Terraform creates the function and then ignores the code.

## Decision

**Option 2.** GitHub Actions deploys the code, and Terraform creates everything around it.

- **Why CI:** every change goes to dev first, but some bugs only show up with real traffic in prod. CodeDeploy can send a small share of the prod traffic to the new version first, and roll back automatically when an alarm fires. A plain `terragrunt apply` switches everyone at once.
- **What CI does:** it publishes a new version with `update-function-code --publish`, and CodeDeploy moves the `live` alias. API Gateway and the SQS trigger always call `live`, never `$LATEST`.
- **What Terraform does:** it creates each function from `s3://image-handler-artifacts-…/current/<env>/<package>.zip`.
  - The release workflow overwrites that file after every deployment that passed its smoke test.
  - Terraform created it once with placeholder content (`lambda-placeholders` unit, `ignore_changes = all`) and never touches it again.

## Consequences

- **A rollback is fast:** traffic goes back to the previous Lambda version, without Terraform.
- **Releases and infrastructure changes are separate,** so each one is smaller and easier to review.
- **Terraform must never overwrite the code.** Two things ensure this:
  1. `ignore_source_code_hash = true`
  2. a **fixed S3 key** for the package. The lambda module has no protection against a changing key: a new key would make Terraform upload that zip. An earlier version built the placeholder zip during `plan`, and its path differed on every machine, so Terraform saw a code change on every run.
- **The `live` alias is created by Terraform with `ignore_changes` on its version,** because CodeDeploy moves it.
- **A rebuilt environment starts with the last tested release,** not a placeholder. Before `current/` existed, a rebuilt dev ran a placeholder processor:
  1. The placeholder failed on S3's test message.
  2. Its alarm fired.
  3. The alarm then stopped the very deployment that would have fixed it.

  With `current/`, the rebuilt processor handled the test message correctly in 3 ms, and no release was needed.
- **The Terraform code doesn't show which version is running.** You have to check AWS (`aws lambda get-alias … --name live`) or the deployment history.
- **After a manual rollback,** `current/<env>/` must also be set back to the good release, or a later rebuild would start with the bad one (see the README, *Rollback*).
