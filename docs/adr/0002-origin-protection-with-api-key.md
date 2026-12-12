# ADR 0002: CloudFront reaches API Gateway with a secret API key header

**Status:** accepted

**Context:** The image API must be reachable only through CloudFront, so the cache can't be bypassed.

**Options:**
- secret header + API key,
- a resource policy with CloudFront IP ranges (shared by all AWS customers),
- IAM/SigV4 (CloudFront can't sign without Lambda@Edge),
- a private API (needs extra networking).

**Decision:** The API requires an API key, and CloudFront sends it as the `x-api-key` origin header.

**Consequences:**
- Direct calls get `403`.
- No extra cost or latency.
- The key is a shared secret: it's stored in the Terraform state and the CloudFront config. Acceptable, because a direct caller is still limited by throttling and signed URLs.
