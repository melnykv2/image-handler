# Serverless Image Handler on AWS

Images are resized on the fly behind CloudFront, using the upstream [Dynamic Image Transformation for Amazon CloudFront](https://github.com/aws-solutions/dynamic-image-transformation-for-amazon-cloudfront) **v8.1.3** (only the Lambda code; see [UPSTREAM.md](application/image-handler/UPSTREAM.md)). Uploads go through a custom event-driven pipeline. Infrastructure: Terragrunt. CI/CD: GitHub Actions with OIDC.

| | dev | prod |
|---|---|---|
| Images | `https://img-dev.vadymthebest.com/…` | `https://img.vadymthebest.com/…`, signed URLs required |
| Release | automatic, all at once | after approval, canary 10 % for 5 min |

## Architecture

![Architecture](docs/diagrams/architecture.drawio.svg)

Diagram source: [`docs/diagrams/architecture.drawio.svg`](docs/diagrams/architecture.drawio.svg), a draw.io / diagrams.net file.

- **Read path:** CloudFront → API Gateway REST → image-handler Lambda (`live` alias) → S3 `originals/`.
  - The CloudFront Function normalizes `Accept`, so WebP and non-WebP responses are cached separately.
  - The API accepts only requests carrying the API key that CloudFront sends ([ADR 0002](docs/adr/0002-origin-protection-with-api-key.md)).
- **Upload path:**
  1. The upload API (API key, [ADR 0003](docs/adr/0003-upload-api-auth.md)) returns a presigned POST for `uploads/<uuid>`: JPEG, PNG, WebP or GIF, ≤ 10 MB, valid 5 min.
  2. S3 → SQS → the processor checks the magic bytes, then:
     - **valid:** copies the file to `originals/` and writes metadata to DynamoDB,
     - **invalid:** deletes it.
  3. After 5 failed attempts, a message goes to the DLQ.
- **Idempotency:** the DynamoDB write is conditional, and an upload that is already gone is skipped.

| Setting | Value | Why |
|---|---|---|
| Image handler | arm64, 1024 MB, 29 s timeout | arm64 is ~20 % cheaper. 1024 MB was measured with Power Tuning ([ADR 0005](docs/adr/0005-lambda-architecture-and-memory.md)). 29 s is the API Gateway limit. |
| Reserved concurrency (image / upload / processor) | dev 5/5/5, prod 20/10/10 | caps load and cost |
| SQS | visibility 180 s, `maxReceiveCount` 5, batch 10, `ReportBatchItemFailures` | visibility = 6 × the processor timeout; only failed messages are retried |
| Lifecycle | `uploads/` after 1 day, old versions after 7/30 days, CloudFront logs after 30/90 days | no forgotten data |
| Log retention | 7 days dev, 30 days prod | |

## Repository layout

```
application/   image-handler (upstream + build.sh), upload-api, processor (Python + tests)
terragrunt/    root.hcl · _catalog/{envcommon,modules} · bootstrap/ · environments/{dev,prod}/ · tools/
.github/       workflows: infra-pr, infra-apply, app-ci, release (+ reusable terragrunt-apply, release-deploy)
docs/          adr/, runbooks/, diagrams/
```

dev and prod use identical unit files; they differ only in `env.hcl`.

## Setup from scratch

For day-to-day deploy, test and clean-up after bootstrap, see [Deploy and test](docs/deploy-and-test.md).

1. **Tools and credentials:** run `mise install`, and configure AWS CLI credentials with admin rights.
2. **Bootstrap** (once per account):
   ```bash
   cd terragrunt/bootstrap/budget && terragrunt backend bootstrap   # state bucket
   cd .. && terragrunt run --all apply
   ```
   While the `acm` unit waits, add its validation CNAME to DNS (`aws acm describe-certificate …`, see [DNS records](#dns-records)).
3. **GitHub:**
   - Repository variables: `AWS_REGION`, `AWS_PLAN_ROLE_ARN`, `AWS_APPLY_ROLE_ARN` (outputs of `bootstrap/github-oidc`), `ARTIFACTS_BUCKET`.
   - Environments `dev` and `prod`, both restricted to `main`. `prod` has a required reviewer.
4. **Environments:** run `terragrunt run --all apply` in `terragrunt/environments/dev`, then in `terragrunt/environments/prod`.
5. **Per environment:**
   - add the CloudFront CNAME (see [DNS records](#dns-records)),
   - confirm the SNS email.
6. **Application:** GitHub → Actions → **release** → *Run workflow* on `main`.
   - It builds, deploys to dev, runs the smoke test, then deploys to prod after approval.
   - Needed on a new account only. Otherwise, functions start with the last tested release from `current/<env>/`.

**Destroy:** `terragrunt run --all destroy` in the environment folder.
- **prod** is protected on purpose: first set `force_destroy = true`, `dynamodb_deletion_protection_enabled = false` and `secret_recovery_window_days = 0` in `env.hcl` (via PR), apply, then destroy.
- **Rebuilding dev:**
  - delete the `img-dev` CNAME first, or CloudFront fails with `CNAMEAlreadyExists`,
  - then add it again with the new address,
  - the upload URL and API key change.

## Deploying

- **Infrastructure:**
  1. A PR runs **infra-pr**: `fmt`, tflint, `trivy config`, `validate`, and a plan of the changed units, posted as a PR comment.
  2. Merging runs **infra-apply**: dev, then prod after approval.

  Bootstrap and `tools/` are applied from a laptop.
- **Application:**
  1. A PR runs **app-ci**: ruff, pytest, the upstream jest tests, `trivy fs`.
  2. Merging (or *Run workflow*) runs **release**:
     1. build the zips **once** per commit, into `releases/<package>-<sha>.zip`,
     2. **dev:** new version → CodeDeploy → smoke test through CloudFront → copy to `current/dev/`,
     3. **prod**, after approval: the same zips, canary.

  Reject the prod approval for dev-only runs.

## Rollback

- **Automatic:** during a deployment, `<function>-live-errors` stops it, and CodeDeploy moves `live` back.
- **Manual (seconds):**
  ```bash
  aws lambda update-alias --function-name image-handler-prod --name live --function-version <previous>
  ```
  Then also copy that release's zip to `current/prod/`, so a rebuild uses it.
- **Proper fix:** `git revert` the change, and let the pipeline deploy it.

## DNS records

These records are given to the mentor / DNS owner (here: added by hand in Namecheap's Zone Editor).

| Record | Value | How to get it |
|---|---|---|
| `_98af3f7b5829834115ecb58b6b734015` CNAME | `_d0ef034a01f11e0d779bee95b951cf1a.wzccmgtwzk.acm-validations.aws.` | `terragrunt output validation_records` in `bootstrap/acm`. Once, **permanent**: the certificate has `prevent_destroy`. |
| `img` CNAME | `d2x9n9r0b5s7j8.cloudfront.net` | `terragrunt output -raw distribution_domain_name` in `environments/prod/cloudfront` |
| `img-dev` CNAME | `d3sf1tmvmhyq9j.cloudfront.net` (changes on rebuild) | the same, in `environments/dev/cloudfront` |

## Costs (per month)

Estimated with the **AWS Pricing Calculator** (`us-east-1`, list prices; only Lambda's free tier is applied by the calculator). Exported estimates: [prod](docs/costs/aws-estimate-prod.csv), [dev](docs/costs/aws-estimate-dev.csv).

Assumptions:
- **prod:** 1 M image requests, 85 % cache hits (150 k reach Lambda), 60 GB transfer, 5 k uploads.
- **dev:** 10 k image requests, 1 GB transfer, 100 uploads.

| Service | dev | prod |
|---|---|---|
| CloudWatch (20 alarm metrics, 8 metrics, 1 dashboard, logs) | $7.41 | $7.73 |
| CloudFront | $0.10 | $6.10 |
| API Gateway | $0.02 | $0.54 |
| Secrets Manager | $0.40 | $0.41 |
| S3 | $0.01 | $0.17 |
| X-Ray | $0.01 | $0.15 |
| Lambda (compute covered by the free tier) | $0.00 | $0.03 |
| SQS | $0.00 | $0.01 |
| DynamoDB | $0.00 | $0.00 |
| **Total** | **$7.93** | **$15.13** |

- **dev is about 93 % CloudWatch,** a fixed cost even without traffic. That's why dev is destroyed when not in use.
- **The real bill is lower:** the first 3 dashboards per account are free (−$3 per environment), and the always-free tier covers CloudFront at this volume.
- **Actual spend so far** was $1.21, covered by credits. The budget is $15/month, with alerts at 80 %, 100 % and 100 % forecast.

## CloudFront invalidation

**Normally it isn't needed:**
- every upload gets a new UUID key,
- the transformation is part of the URL,
- errors are cached for only 10 s,
- a new cache policy means a new cache key.

**Invalidate only when:**
- a bad release cached **wrong images**,
- an image must be **removed immediately** (legal request),
- the output for the **same URL** changes on purpose (e.g. `AUTO_WEBP` switched on),
- the **signing key leaked** and was rotated.

```bash
aws cloudfront create-invalidation --distribution-id <id> --paths "/*"
```

This is a manual step, deliberately not part of the release: invalidating on every deploy would empty the cache for nothing.

## Accepted risks

- **No WAF** (`AWS-0011`): optional, and at least $5/month. Throttling, reserved concurrency and signed URLs limit abuse.
- **SNS without KMS** (`AWS-0095`): alerts contain no sensitive data.
- **The apply role is admin:** Terraform creates IAM roles anyway. The role is usable only from the `dev`/`prod` environments (`main`), and prod needs approval.
- **The signing key isn't rotated automatically:** rotation invalidates all signed URLs.
- **MEDIUM CVEs don't block releases:** e.g. `fast-xml-parser` in upstream, fixed with the next upstream update.
- **A full re-run of a release rebuilds the zips** for the same commit (builds aren't byte-reproducible).

## Further documentation

- [Deploy and test](docs/deploy-and-test.md): step by step, from deploy to upload, transformed images and clean-up
- [ADRs](docs/adr/)
- [Runbooks](docs/runbooks/), one per alarm type
- module READMEs in `terragrunt/_catalog/modules/*/`
