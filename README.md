# Serverless Image Handler on AWS (Terragrunt)

On-the-fly image transformation (resize, crop, format conversion) behind CloudFront, plus an event-driven upload pipeline. The image-handler Lambda is the upstream code of [Dynamic Image Transformation for Amazon CloudFront](https://github.com/aws-solutions/dynamic-image-transformation-for-amazon-cloudfront) at tag **v8.1.3** (vendored, see [`application/image-handler/UPSTREAM.md`](application/image-handler/UPSTREAM.md)). Everything else is my own work: all infrastructure as Terragrunt code (no CDK), the upload service, CI/CD with GitHub Actions, and monitoring.

| | dev | prod |
|---|---|---|
| Images | `https://img-dev.vadymthebest.com/…` | `https://img.vadymthebest.com/…` (signed URLs required) |
| Region | `us-east-1` | `us-east-1` |
| Release strategy | CodeDeploy all-at-once, automatic | CodeDeploy canary 10 % for 5 min, after manual approval |

**Contents:**
1. [Architecture](#architecture)
2. [Repository layout](#repository-layout)
3. [Environments](#environments)
4. [Setup from scratch](#setup-from-scratch)
5. [Deploying changes](#deploying-changes)
6. [Rollback](#rollback)
7. [Using the service](#using-the-service)
8. [DNS records](#dns-records)
9. [Monitoring](#monitoring)
10. [Costs](#costs)
11. [Security notes and known limitations](#security-notes-and-known-limitations)
12. [Further documentation](#further-documentation)

## Architecture

![Architecture](docs/diagrams/architecture.drawio.svg)

The diagram is an editable draw.io file: open [`docs/diagrams/architecture.drawio.svg`](docs/diagrams/architecture.drawio.svg) in [diagrams.net](https://app.diagrams.net) or the draw.io desktop app.

**Image delivery (read path).**
1. CloudFront terminates HTTPS on the environment's subdomain.
2. A CloudFront Function (from upstream) normalizes the `Accept` header, so the cache key only varies by what changes the result (path, query string, WebP support).
3. On a cache miss, CloudFront calls the REST API and adds the API key as the `x-api-key` header. The API rejects every request without the key, so the API can only be used through CloudFront ([ADR 0002](docs/adr/0002-origin-protection-with-api-key.md)).
4. The API calls the image handler's `live` alias.
5. The function reads the original from `originals/` in the images bucket and transforms it with `sharp`.

**Upload (write path).**
1. A trusted client calls the upload API with its API key and gets a **presigned POST** for `uploads/<uuid>.<ext>`. The presigned POST is limited to the declared image type, 10 MB, and 5 minutes ([ADR 0003](docs/adr/0003-upload-api-auth.md)).
2. The client uploads the file directly to S3. Lambda never handles the file bytes.
3. S3 sends an event to SQS, and the processor receives it in batches of up to 10.
4. The processor checks the size and the **magic bytes** (JPEG, PNG, GIF, WebP).
   - **Valid file:** it copies the file to `originals/` and writes the metadata to DynamoDB.
   - **Invalid file:** it deletes the file.
5. After 5 failed attempts, a message moves to the DLQ.

**The processor is idempotent.**
- An upload that is already gone (processed earlier) is skipped.
- The DynamoDB write is conditional (`attribute_not_exists`).
- Copying the same object twice gives the same result.

**Release path.** GitHub Actions builds one zip per commit, then publishes a new Lambda version and lets CodeDeploy move the `live` alias. If the `live` alias reports errors during a deployment, CodeDeploy rolls back automatically ([ADR 0004](docs/adr/0004-release-strategy.md)). Terraform creates the functions but never deploys code ([ADR 0001](docs/adr/0001-lambda-code-ownership.md)).

### Key parameters and why

| Parameter | Value | Reason |
|---|---|---|
| Image handler runtime / architecture | Node.js 24, `arm64` | Upstream's runtime. Graviton is about 20 % cheaper per GB-second; `sharp` is installed for `linux-arm64` during the build ([ADR 0005](docs/adr/0005-lambda-architecture-and-memory.md)) |
| Image handler memory / timeout | 1024 MB / 29 s | Measured with AWS Lambda Power Tuning: 3.6× faster than 256 MB for 11 % more cost; more memory doesn't pay off. 29 s is the API Gateway integration limit. |
| Reserved concurrency (image / upload / processor) | dev 5 / 5 / 5, prod 20 / 10 / 10 | Caps the blast radius and the bill during a traffic spike |
| API throttling (image / upload) | dev 10 / 2 rps, prod 50 / 10 rps (burst ×2) | Stage throttling in front of reserved concurrency |
| SQS visibility timeout | 180 s | 6 × the processor timeout (30 s), as AWS recommends for Lambda consumers |
| `maxReceiveCount` | 5 | Survives transient errors (throttling, S3 eventual consistency) without retrying a poison message forever |
| Batch size | 10 | Few, cheap invocations. `ReportBatchItemFailures` retries only the failed messages. |
| Event source maximum concurrency | equal to the processor's reserved concurrency | The queue never pushes more than the function may run, so there are no throttles |
| DLQ retention | 14 days | Time to investigate and redrive |
| Uploads lifecycle | `uploads/` expires after 1 day | Abandoned or unprocessed uploads don't accumulate |
| CloudFront cache TTL | default 1 day, max 1 year, errors 10 s | Image variants never change for the same URL. Errors are cached briefly. |
| Log retention | dev 7 days, prod 30 days | Requirement; CloudFront logs in S3 expire after 30 / 90 days |

## Repository layout

```
application/
  image-handler/     upstream image-handler (v8.1.3) + build.sh (esbuild bundle, sharp for linux-arm64)
  upload-api/        presigned POST service (Python) + tests
  processor/         SQS consumer: validate, move, record metadata (Python) + tests
terragrunt/
  root.hcl           remote state (S3, use_lockfile), provider generation, default tags
  _catalog/
    envcommon/       shared configuration per component (module source + inputs + dependencies)
    modules/         custom modules, each with a README
  bootstrap/         once per account: budget, OIDC roles, ACM certificate, artifacts bucket,
                     Lambda placeholder packages, API Gateway logging role
  environments/
    dev/  prod/      16 identical units each; only env.hcl differs
  tools/             temporary tools (Lambda Power Tuning), not part of an environment
.github/
  workflows/         infra-pr, infra-apply, app-ci, release (+ reusable terragrunt-apply, release-deploy)
  scripts/           smoke_test.py
docs/
  adr/  runbooks/  diagrams/  cache-invalidation.md
mise.toml            pinned tool versions (terraform, terragrunt, tflint, trivy, terraform-docs, node, python)
```

Each unit in `environments/<env>/` is two includes, `root.hcl` and its `_catalog/envcommon/<component>.hcl`. So dev and prod share the same code, and `diff -r terragrunt/environments/dev terragrunt/environments/prod` only shows `env.hcl`.

## Environments

| Setting (`env.hcl`) | dev | prod |
|---|---|---|
| Signed URLs (`ENABLE_SIGNATURE`) | No | **Yes** |
| CodeDeploy configuration | `LambdaAllAtOnce` | `LambdaCanary10Percent5Minutes` |
| `force_destroy` on buckets | true | false |
| DynamoDB PITR / deletion protection | off / off | on / on |
| Secret recovery window | 0 days | 7 days |
| Noncurrent object versions kept | 7 days | 30 days |
| Log retention (CloudWatch / CloudFront logs in S3) | 7 / 30 days | 30 / 90 days |
| Reserved concurrency (image / upload / processor) | 5 / 5 / 5 | 20 / 10 / 10 |
| API throttling (image / upload), rps | 10 / 2 | 50 / 10 |

Dev is meant to be destroyed when not in use, and rebuilt with one command (see [Rebuild dev](docs/runbooks/rebuild-dev.md)).

## Setup from scratch

### Prerequisites

- An AWS account with an IAM user (or SSO) with administrator rights, configured in the AWS CLI. The setup is done from a laptop once. After that, CI does the work.
- The domain's DNS zone (here: Namecheap). DNS isn't managed by Terraform, so you add records by hand.
- [mise](https://mise.jdx.dev). In the repository root, run `mise install`. It installs exactly the versions in `mise.toml`.
- A GitHub repository with Actions enabled.

### 1. Bootstrap (once per account)

```bash
cd terragrunt/bootstrap/budget
terragrunt backend bootstrap          # creates the state bucket from root.hcl: versioning, encryption, Block Public Access
cd ..
terragrunt run --all apply            # budget, github-oidc, s3-artifacts, lambda-placeholders, apigw-account, acm
```

**The ACM unit waits until its DNS validation record exists.** While it waits:
1. Get the record from the certificate:
   ```bash
   aws acm describe-certificate --region us-east-1 \
     --certificate-arn "$(aws acm list-certificates --region us-east-1 --query 'CertificateSummaryList[?DomainName==`*.vadymthebest.com`].CertificateArn' --output text)" \
     --query 'Certificate.DomainValidationOptions[0].ResourceRecord'
   ```
2. Add it as a CNAME in the DNS zone.

The certificate has `prevent_destroy`, so the record stays valid permanently and renews automatically. If the apply times out, run it again after adding the record.

**Before running it for your own setup,** update `github_repo` in `bootstrap/github-oidc/terragrunt.hcl` to your own repository. It uses GitHub's immutable `sub` format, `owner@<owner-id>/repo@<repo-id>`; the IDs are returned by `gh api repos/<owner>/<repo> --jq '.owner.id, .id'`.

### 2. GitHub configuration

**Repository variables** (Settings → Secrets and variables → Actions → **Variables**, not secrets: none of them is secret):

| Variable | Value |
|---|---|
| `AWS_REGION` | `us-east-1` |
| `AWS_PLAN_ROLE_ARN` | `cd terragrunt/bootstrap/github-oidc && terragrunt output -raw plan_role_arn` |
| `AWS_APPLY_ROLE_ARN` | `… terragrunt output -raw apply_role_arn` |
| `ARTIFACTS_BUCKET` | `image-handler-artifacts-<account-id>` |

**Environments** (Settings → Environments): `dev` and `prod`, both with deployment branches limited to `main`. `prod` also has a required reviewer.

No AWS keys are stored in GitHub. Workflows log in with OIDC.

### 3. Environments

```bash
cd terragrunt/environments/dev && terragrunt run --all apply     # 16 units, about 10 minutes (mostly CloudFront)
cd ../prod && terragrunt run --all apply
```

After the first setup, every infrastructure change goes through a pull request (see below).

**Functions start with the last tested release from `current/<env>/`, or with a placeholder on a brand-new account.** For each environment:

1. **Add the CNAME for the CloudFront distribution** (see [DNS records](#dns-records)).
2. **Confirm the subscription email** "AWS Notification - Subscription Confirmation", so alarms reach you.
3. **On a brand-new account only, deploy the application:** GitHub → Actions → **release** → *Run workflow* on `main`.
4. **Check:** the release's smoke test requests a resized image through CloudFront and checks the status, `Content-Type` and dimensions.

### Destroying an environment

```bash
cd terragrunt/environments/dev && terragrunt run --all destroy
```

**For prod,** first set `force_destroy = true` and `dynamodb_deletion_protection_enabled = false` in `env.hcl`, and apply. Its data is protected on purpose.

**Bootstrap is destroyed last.** The ACM certificate refuses (`prevent_destroy`). That's intentional.

## Deploying changes

### Infrastructure (`terragrunt/**`)

1. Open a pull request. **infra-pr** runs:
   - `terraform fmt -check` and `terragrunt hcl fmt --check`
   - tflint (AWS ruleset)
   - `trivy config` (fails on HIGH/CRITICAL)
   - `validate` for all units
   - `plan` for the changed units only (`--filter "[origin/main...HEAD]"`)

   The plan summary is posted as a PR comment.
2. Merge. **infra-apply** applies dev automatically, then waits for approval in the `prod` environment and applies prod.
3. Concurrency groups (`infra-dev`, `infra-prod`) prevent parallel applies to the same environment.

Bootstrap and `tools/` units aren't applied by CI. They're applied from a laptop with administrator credentials.

### Application (`application/**`)

1. Open a pull request. **app-ci** runs:
   - ruff
   - pytest (upload-api, processor)
   - the upstream jest tests
   - `trivy fs` (dependencies and secrets; fails on HIGH/CRITICAL)
2. Merge. **release** runs:
   1. the same checks
   2. **build once:** `image-handler-<sha>.zip`, `upload-api-<sha>.zip`, `processor-<sha>.zip` → `s3://image-handler-artifacts-…/releases/`
   3. **dev:** `update-function-code --publish` → CodeDeploy moves `live` → smoke test through CloudFront → copy the zips to `current/dev/`
   4. **prod**, after approval in the `prod` environment: the **same zips**, canary 10 % for 5 minutes, smoke test, `current/prod/`

**To deploy without a code change** (e.g. after rebuilding an environment): Actions → **release** → *Run workflow*.

**Approve prod only when the change should reach users.** For drills or redeploys that only concern dev, reject the prod approval. The run then ends as "dev only".

## Rollback

| Situation | What to do |
|---|---|
| **During a deployment**, errors on the `live` alias | Nothing. The `<function>-live-errors` alarm stops the deployment, and CodeDeploy moves `live` back within seconds. The workflow fails, so you see it. |
| **After a deployment**, a bad version is live (emergency) | Move the alias back by hand (seconds, see below). |
| **The proper fix** | `git revert` the change and let the release pipeline deploy the result. That way, git, `releases/` and `current/` all show the version that runs. |

```bash
F=image-handler-prod                     # or image-handler-upload-api-prod, image-handler-processor-prod
aws lambda list-aliases --function-name "$F" --query 'Aliases[].[Name,FunctionVersion]' --output text
aws lambda list-versions-by-function --function-name "$F" --query 'Versions[-5:].[Version,LastModified,Description]' --output text
aws lambda update-alias --function-name "$F" --name live --function-version <previous-version>
```

**After a manual rollback, update `current/<env>/`.** That file is what a rebuilt environment starts with:

```bash
aws s3 cp s3://image-handler-artifacts-<account-id>/releases/image-handler-<good-sha>.zip \
          s3://image-handler-artifacts-<account-id>/current/prod/image-handler.zip
```

Infrastructure changes are rolled back the same way as they're made: revert the commit, and go through PR → apply.

## Using the service

### Requesting images

The image handler accepts Thumbor-style URLs on the environment's domain:

```
https://img-dev.vadymthebest.com/fit-in/600x400/originals/<id>.jpg
https://img-dev.vadymthebest.com/300x200/filters:grayscale()/originals/<id>.jpg
```

With `Accept: image/webp`, the response is WebP (`AUTO_WEBP`). Browsers send this header themselves.

**Prod requires a signature:** `?signature=<hex HMAC-SHA256 of the path>`. The key is the `signing-key` field of the secret `image-handler-signing-key-prod`. The secret never leaves AWS, so signatures are created on your backend, for example:

```bash
KEY=$(aws secretsmanager get-secret-value --secret-id image-handler-signing-key-prod \
        --query SecretString --output text | jq -r '."signing-key"')
P="/fit-in/300x200/originals/<id>.jpg"
SIG=$(printf '%s' "$P" | openssl dgst -sha256 -hmac "$KEY" -hex | awk '{print $NF}')
curl -s -o /dev/null -w "%{http_code} %{content_type}\n" "https://img.vadymthebest.com$P?signature=$SIG"
```

Unsigned requests in prod are answered with `403`. Signatures stop anyone from generating unlimited image variants, each of which would cost a Lambda invocation and cache space.

### Uploading images

```bash
cd terragrunt/environments/dev
URL=$(cd rest-api-upload && terragrunt output -raw invoke_url)
KEY=$(aws apigateway get-api-keys --name-query image-handler-upload-dev-clients \
        --include-values --query 'items[0].value' --output text)

# 1. Ask for a presigned POST (content_type: image/jpeg, image/png, image/webp or image/gif)
curl -s -X POST "$URL/upload" -H "x-api-key: $KEY" -H "Content-Type: application/json" \
     -d '{"content_type": "image/jpeg"}' > presign.json

# 2. Upload the file with the returned fields; the file must be the last form field
FORM=(); for k in $(jq -r '.fields | keys[]' presign.json); do
  FORM+=(--form-string "$k=$(jq -r --arg k "$k" '.fields[$k]' presign.json)"); done
curl -s -o /dev/null -w "%{http_code}\n" "${FORM[@]}" -F "file=@photo.jpg;type=image/jpeg" "$(jq -r .url presign.json)"   # 204

# 3. A few seconds later the image is available under originals/ with the same id
jq -r .key presign.json | sed 's#^uploads/#originals/#'
```

The upload URL and the API key change when an environment is rebuilt. Clients need the new values.

## DNS records

The zone is hosted outside AWS (Namecheap). These are the records to give the DNS owner (here: added by hand in Namecheap's Zone Editor):

| Record | Type | Value | How to get it |
|---|---|---|---|
| `_98af3f7b5829834115ecb58b6b734015.vadymthebest.com` | CNAME | `_d0ef034a01f11e0d779bee95b951cf1a.wzccmgtwzk.acm-validations.aws.` | ACM validation, **permanent** (see [Bootstrap](#1-bootstrap-once-per-account)). Never changes, because the certificate is never recreated. |
| `img.vadymthebest.com` | CNAME | `d2x9n9r0b5s7j8.cloudfront.net` | `cd terragrunt/environments/prod/cloudfront && terragrunt output -raw distribution_domain_name` |
| `img-dev.vadymthebest.com` | CNAME | `d3sf1tmvmhyq9j.cloudfront.net` (as of 2026-12-10) | `cd terragrunt/environments/dev/cloudfront && terragrunt output -raw distribution_domain_name` |

**Rules learned from rebuilding dev:**
- **Delete the old `img-dev` record before rebuilding dev.** CloudFront refuses to attach a domain whose CNAME still points to another distribution (`CNAMEAlreadyExists`).
- Use a **TTL of 300 s**, so changes take effect quickly.
- Check the record directly at the zone's name server: `dig +short CNAME img-dev.vadymthebest.com @dns1.namecheaphosting.com`.

## Monitoring

**Dashboard per environment** (`image-handler-<env>`; link: `cd terragrunt/environments/<env>/monitoring && open "$(terragrunt output -raw dashboard_url)"`):
- CloudFront: requests, 4xx/5xx rates, cache hit rate (additional metrics are enabled)
- each API: requests, 4xx/5xx, latency, integration latency
- each function: invocations, errors, throttles, concurrency, duration p50/p95/p99
- SQS queue depth and age of the oldest message, DLQ
- DynamoDB throttles
- the status of all alarms

**17 alarms per environment, each with a runbook.** Each alarm's description names its runbook, and SNS sends an email when an alarm fires:
- Lambda error rate > 5 %, throttles > 0, p95 duration > 80 % of the timeout: each for all three functions
- API 5XX for both APIs
- CloudFront `5xxErrorRate` (in `us-east-1`)
- DLQ not empty
- oldest upload older than 10 minutes
- the three `live-errors` alarms used by CodeDeploy for rollback

**Saved Logs Insights queries** (`image-handler-<env>/…`): errors, slowest invocations, cold starts (`Init Duration`), top transformations, slowest API requests, top paths, top upload clients.

**Logs:**
- Lambda logs are JSON.
- API Gateway access logs are JSON in CloudWatch.
- CloudFront standard logs go to S3, with a lifecycle rule.
- X-Ray tracing is enabled on all functions and APIs.

## Costs

The estimate uses `us-east-1` list prices (December 2026) without free tier or credits. It's based on these assumptions:
- **dev:** 10,000 image requests and 100 uploads per month
- **prod:** 1 million image requests per month with an 85 % CloudFront cache hit rate (150,000 reach Lambda), 60 KB per response, 5,000 uploads

| Service | dev / month | prod / month | Notes |
|---|---|---|---|
| CloudFront | $0.06 | $6.10 | 60 GB × $0.085 + 1 M HTTPS requests × $1.00/M |
| CloudWatch alarms | $2.00 | $2.00 | 14 single-metric alarms × $0.10 + 3 error-rate alarms (2 metrics each) × $0.20 |
| CloudFront additional metrics | ≤ $2.40 | $2.40 | 8 custom metrics × $0.30, only for hours with traffic |
| API Gateway REST | $0.02 | $0.55 | $3.50 per million requests reaching the origin |
| Lambda (arm64) | < $0.01 | $0.35 | 150 k × 150 ms × 1 GB = 22,500 GB-s + requests |
| X-Ray | $0.03 | $0.75 | $5 per million traces |
| Secrets Manager | $0.40 | $0.40 | one secret per environment |
| CloudWatch Logs | $0.01 | $0.20 | about 0.4 GB ingested in prod |
| S3 (images, logs) | $0.01 | $0.30 | storage, GET/PUT/COPY, CloudFront log delivery |
| SQS, DynamoDB, SNS | < $0.01 | $0.02 | on-demand; tiny volumes |
| CodeDeploy (Lambda), ACM, Budgets (2 free) | $0 | $0 | |
| **Total (list price)** | **≈ $5** | **≈ $13** | |

- **Fixed costs dominate.** About $4.80 per environment is alarms, metrics and the secret, whatever the traffic. Variable costs in prod are mostly CloudFront data transfer.
- **The AWS always-free tier** (CloudFront 1 TB and 10 M requests, Lambda 1 M requests and 400,000 GB-s, 10 alarms, 100,000 traces) brings prod to about **$5** at this volume.
- **Bootstrap** costs cents (state and artifact storage).
- **Actual spend** from 2026-11-25 to 2026-12-10 was **$1.21** in usage, fully covered by credits. The monthly AWS Budget is $15, with alerts at 80 %, 100 %, and 100 % forecasted.
- **Ways to save:**
  - Destroy dev when it's not in use (about $5 per month).
  - Drop the CloudFront additional metrics in dev.
  - Higher cache hit rates reduce API Gateway and Lambda costs, since only cache misses reach the origin.

## Security notes and known limitations

**What's in place:**
- **GitHub → AWS:** OIDC only, no keys stored in GitHub. Separate roles for plan (read-only + state) and apply, both trusting only this repository, by `sub` (pull requests / `main`, or the `dev` / `prod` GitHub environments).
- **Workflows:** all actions pinned by SHA, `permissions:` set per job (`id-token: write` only where a job logs in to AWS).
- **Buckets:** Block Public Access on all, encryption, TLS-only bucket policies.
- **Lambda roles:** least privilege. The image handler can only read `originals/*` and its secret. The processor can only read and delete `uploads/*` and write `originals/*`.
- **Image API:** reachable only through CloudFront (API key header). Prod requires signed URLs.
- **The signing key** is generated by Terraform as an ephemeral value and written with `secret_string_wo`. It never appears in the state.
- **Scans:** `trivy config` on all modules and `trivy fs` on the application, both blocking on HIGH/CRITICAL.

**Accepted risks (documented decisions, not oversights):**
- **No WAF** in front of CloudFront (trivy `AWS-0011`). It's an optional extra in the assignment and costs at least $5 per month per web ACL. Signed URLs, throttling and reserved concurrency limit abuse instead.
- **SNS topics aren't encrypted with KMS** (trivy `AWS-0095`). Alarm messages contain no sensitive data and are delivered by plain email anyway.
- **The apply role has `AdministratorAccess`.** Terraform creates IAM roles, so any role that can apply this code is effectively admin. The controls are around it: changes only via reviewed PRs to `main`, the role is usable only from the `dev` / `prod` environments (branch `main`), and prod needs approval. The release workflows also use this role. A narrower deploy role would be a sensible next step.
- **The URL-signing key isn't rotated automatically.** Rotation invalidates every signed URL in use, so it's a manual, planned operation.
- **Medium-severity dependency findings don't block releases.** Currently known: `fast-xml-parser` CVE-2026-141469 (MEDIUM) in the upstream image handler, fixed in 5.12.1. It will be picked up with the next upstream update.
- **Builds aren't byte-reproducible.** A full re-run of the release workflow for the same commit rebuilds the packages and replaces the zips in `releases/`, so Lambda publishes a new version with the same source code. A conditional upload (`--if-none-match '*'`) would make the zips strictly immutable.
- **An alarm that's already firing blocks a deployment,** even one that would fix the problem (seen while rebuilding dev). Check alarm states before releasing; see [Release stopped](docs/runbooks/release-stopped.md).

## Further documentation

- **Architecture decisions:** [docs/adr/](docs/adr/)
  - [0001 Lambda code ownership](docs/adr/0001-lambda-code-ownership.md)
  - [0002 Origin protection](docs/adr/0002-origin-protection-with-api-key.md)
  - [0003 Upload API authentication](docs/adr/0003-upload-api-auth.md)
  - [0004 Release strategy](docs/adr/0004-release-strategy.md)
  - [0005 Lambda architecture and memory](docs/adr/0005-lambda-architecture-and-memory.md)
- **Runbooks** (one per alarm, plus operations): [docs/runbooks/](docs/runbooks/README.md)
- **When to invalidate the CloudFront cache:** [docs/cache-invalidation.md](docs/cache-invalidation.md)
- **Module documentation:** a `README.md` in each folder under [`terragrunt/_catalog/modules/`](terragrunt/_catalog/modules/). Regenerate after changing a module:
  `terraform-docs markdown table --output-file README.md --output-mode inject terragrunt/_catalog/modules/<module>`
- **Upstream code and how to update it:** [`application/image-handler/UPSTREAM.md`](application/image-handler/UPSTREAM.md)
