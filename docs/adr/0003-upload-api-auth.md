# ADR 0003: API keys for the upload API, presigned POST for the files

**Status:** accepted

**Context:** The uploaders are a few trusted backends. The files must be limited by type and size.

**Decision:**
- **One API key + usage plan per client.**
  - Cognito targets end-user logins, and there's no UI here.
  - IAM would require AWS credentials on every client.
- **The function returns a presigned POST**, not a PUT. Only a POST policy can enforce the `Content-Type` and `content-length-range` (1 B – 10 MB). The key `uploads/<uuid>` is chosen by the server, and the policy expires after 5 min.

**Consequences:**
- Lambda never handles file bytes.
- The declared type can be faked, so the processor checks the magic bytes.
- A key identifies an application, not a person.
