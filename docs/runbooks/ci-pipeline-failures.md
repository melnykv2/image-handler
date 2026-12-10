# Runbook: CI pipeline failures

## Symptom

A GitHub Actions run fails, never starts, or waits forever.

## Diagnosis and resolution

| Symptom | Likely cause | What to do |
|---|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | The token's `sub` doesn't match the role's trust policy | Find the `AssumeRoleWithWebIdentity` event in **CloudTrail**: it shows the exact `sub` GitHub sent. Compare it with `github_repo` in `bootstrap/github-oidc`. |
| Run shows `startup_failure`, or stays *Queued* | GitHub Actions incident | Check [githubstatus.com](https://www.githubstatus.com). Wait, then re-run. Nothing on the AWS side is affected. |
| *Waiting for review* | The prod job waits for approval in the `prod` environment | Approve or reject (Review deployments). Pending approvals expire after 30 days. |
| Provider download / checksum errors in plan | `.terraform.lock.hcl` lacks the `linux_amd64` hashes | Run `terragrunt run --all -- providers lock -platform=darwin_arm64 -platform=linux_amd64` and commit the lock files. |
| `Error acquiring the state lock` | Another run (or a laptop) holds the lock, or a run was killed | Wait for the other run. If none is running, check `s3://image-handler-tfstate-…/<unit>/terraform.tfstate.tflock`, and remove it only after confirming nothing is applying (`terragrunt force-unlock <id>`). |
| Plan fails with `Unsupported attribute` on a dependency | A `mock_outputs` block doesn't match the real outputs | Make the mock contain the same output names and keys the code reads. |
| `trivy` or `tflint` fails | A new finding | Fix it. Accept a finding only with a reason in `.trivyignore`. |

### Known causes

- **OIDC suddenly denied (happened):** GitHub changed new repositories to the **immutable `sub` format** (`repo:owner@<owner-id>/repo@<repo-id>:…`). The roles trusted the old `repo:owner/repo:…` format. CloudTrail showed the actual `sub`, and `github_repo` was updated to include both IDs (the first attempt missed the owner ID).
- **GitHub outage (happened):** runs showed `startup_failure` and stayed queued for a while. Nothing was wrong in the repository. They succeeded after the incident ended.
- **Missing linux hashes (happened):** the lock files were created on macOS only, so CI couldn't verify the providers.
- **Repository variables saved as environment variables (happened):** workflows saw empty role ARNs. They must be **repository** variables (Settings → Secrets and variables → Actions → Variables).
