# Runbooks

Each runbook follows **symptom → diagnosis → resolution**. Each alarm's description names its runbook. In the commands below, `<env>` is `dev` or `prod`, and the account is `902655104785` in `us-east-1`.

| Runbook | Triggered by |
|---|---|
| [DLQ not empty](dlq-not-empty.md) | `image-handler-<env>-dlq-not-empty` |
| [Upload queue too old](upload-queue-too-old.md) | `image-handler-<env>-upload-queue-too-old` |
| [Lambda errors](lambda-errors.md) | `<function>-error-rate` |
| [Lambda throttles](lambda-throttles.md) | `<function>-throttles` |
| [Lambda slow](lambda-slow.md) | `<function>-duration-p95` |
| [API 5XX](api-5xx.md) | `image-handler-<env>-api-5xx`, `image-handler-upload-<env>-api-5xx` |
| [CloudFront 5xx](cloudfront-5xx.md) | `image-handler-<env>-cloudfront-5xx-rate` |
| [Release stopped / rollback](release-stopped.md) | `<function>-live-errors`, a failed release workflow |
| [CI pipeline failures](ci-pipeline-failures.md) | a failed or stuck GitHub Actions run, OIDC errors |
| [Rebuild dev](rebuild-dev.md) | planned: destroy and recreate dev |

**First steps for any alarm:**
1. Open the dashboard: `cd terragrunt/environments/<env>/monitoring && open "$(terragrunt output -raw dashboard_url)"`
2. Check whether a release or an infrastructure apply ran just before. Most incidents follow a change.
3. Use the saved Logs Insights queries `image-handler-<env>/errors` and `…/slowest-invocations`.
