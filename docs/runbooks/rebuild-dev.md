# Runbook: Rebuild dev from scratch

A planned procedure: destroy dev (to save money, or to prove it can be rebuilt) and create it again. It takes **about 15 minutes**, with **3 manual steps** (2 DNS edits, 1 email confirmation).

**Only dev is affected.** Bootstrap (state, roles, certificate, `current/` packages) and prod stay as they are. **Lost:** dev's images, metadata and logs (test data only).

## Steps

1. **Preparation:**
   ```bash
   aws sts get-caller-identity --query Arn --output text   # your admin user
   ```
   Make sure no GitHub Actions run is in progress.
2. **Delete the `img-dev` CNAME at Namecheap.** Keep `_98af3f7b…` (certificate) and `img` (prod). Check:
   ```bash
   dig +short CNAME img-dev.vadymthebest.com @dns1.namecheaphosting.com     # must be empty
   ```
   **Why:** CloudFront refuses to attach `img-dev` while it still points to the old distribution (`CNAMEAlreadyExists`).
3. **Destroy:**
   ```bash
   cd terragrunt/environments/dev
   terragrunt run --all destroy
   ```
   Check the list of units: 16, all `environments/dev/…`.
4. **Rebuild:** `terragrunt run --all apply`. Functions start with the last tested release from `current/dev/`.
5. **Add the CNAME:**
   - `img-dev` → `$(cd cloudfront && terragrunt output -raw distribution_domain_name)`, TTL 300.
   - **Check the name character by character** (`img-dev`, not `dev-img`), then check it with `dig` as in step 2.
6. **Confirm the email** "AWS Notification - Subscription Confirmation" for `image-handler-dev-alerts`.
7. **Test:** an upload and a resized image through `img-dev` (README, *Using the service*). The upload URL and API key are new.

## If something goes wrong

| Symptom | Fix |
|---|---|
| `CNAMEAlreadyExists` during the apply | The old CNAME still exists, or is cached (old TTL 4 h). Delete it, wait, then run the apply again. It only creates what's missing. |
| `BucketNotEmpty` during the destroy | New CloudFront logs arrived while the bucket was being emptied. Run the destroy again. |
| The tag search still lists dev resources | The tag index lags by a few minutes. Ask the service directly, e.g. `aws cloudfront get-distribution --id …`. |
| A release stops on an alarm right after the rebuild | See [Release stopped](release-stopped.md). Expected only if `current/dev/` still held placeholders. |

## History

| Date | Result |
|---|---|
| 2026-12-10, rebuild 1 | **CloudFront failed** with `CNAMEAlreadyExists`, fixed by deleting the CNAME. **The processor started as a placeholder:** S3's test message went to the DLQ, and the release was blocked by the firing alarm (roll forward + redrive). |
| 2026-12-10, rebuild 2 | **Same blocked release.** It led to the `current/` packages (ADR 0001). |
| 2026-12-10, rebuild 3 | **Clean:** functions started with the real code, the test message was ignored, and no release was needed. |
