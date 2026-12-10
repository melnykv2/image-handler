# ADR 0002: CloudFront reaches API Gateway with a secret API key header

- Status: accepted
- Date: 2026-12-11 (decision taken while building; recorded at the end)

## Context

Images must be served **only through CloudFront**. If the REST API were reachable directly:
- the cache would be bypassed,
- every request would run Lambda,
- prod's throttling and URL signing would be the only protection.

The assignment asks to protect the origin and justify the method.

## Options

1. **Secret header:** CloudFront adds `x-api-key` with a value only it knows, and the API requires an API key (usage plan).
2. **Resource policy limited to CloudFront's IP ranges:** the ranges are large, change over time, and are shared by all CloudFront customers, so anyone with their own distribution could still reach the API.
3. **IAM authorization (SigV4):** CloudFront can't sign requests to API Gateway without Lambda@Edge (more code, cost and latency). Origin Access Control doesn't support API Gateway as an origin.
4. **Private API + VPC endpoint:** CloudFront can't reach a private REST API without additional networking. Too complex for this service.

## Decision

**Option 1.**
- The `rest-api` module creates an API key and a usage plan, and sets `api_key_required = true` on the method.
- The `cloudfront-image` module sends the key as the custom origin header `x-api-key`.
- The usage plan also applies throttling, in addition to the stage throttling.

## Consequences

- **A direct call** to `https://<id>.execute-api.us-east-1.amazonaws.com/live/…` returns `403 Forbidden`. Through CloudFront, it works.
- **No extra components, no added latency, and no extra cost.**
- **The key is a shared secret, not a strong identity.** Its value is in the Terraform state (encrypted S3, restricted access) and in the CloudFront configuration. Anyone who can read either can call the API directly. That's acceptable here: the damage would be bypassing the cache, still limited by throttling, reserved concurrency and, in prod, signed URLs.
- **Rotation:** create a new key in Terraform and apply. CloudFront and the usage plan are updated in the same apply.
