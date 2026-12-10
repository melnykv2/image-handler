# ADR 0003: Upload API secured with API keys; files go to S3 with a presigned POST

- Status: accepted
- Date: 2026-12-11 (decision taken while building; recorded at the end)

## Context

Clients upload images into `uploads/`. The assignment requires:
- a presigned URL with **type and size restrictions**,
- an authentication method for the upload API (API key + usage plan, Cognito or IAM), with a justification.

The expected clients are a small number of **trusted backends** (e.g. a CMS), not anonymous end users.

## Decision

**1. Authentication: API key + usage plan** on the upload REST API, one key per client.
- **Cognito** would be right for end users logging in through a browser. There's no such UI here, and it would add a user pool, hosted UI and token handling.
- **IAM (SigV4)** would require every client to have AWS credentials.
- **API keys** are the simplest option that identifies and throttles each client separately.

**2. The upload itself: a presigned POST**, not a presigned PUT. Only a POST policy can enforce conditions that S3 checks:
- `Content-Type` equals the declared type (JPEG, PNG, WebP, GIF),
- `content-length-range` 1 byte … 10 MB,
- the key is fixed to `uploads/<uuid>.<ext>`, chosen by the server, not the client,
- the policy expires after 5 minutes.

**3. Lambda never handles file bytes.** The client uploads directly to S3.

## Consequences

- **Small and cheap:** a 128 MB function that only signs.
- **The client's declared type isn't trusted:** the processor checks the **magic bytes** of every upload, and deletes files that aren't real images.
- **An API key identifies a client application, not a person,** and has to be kept secret by the client. A leaked key allows uploads up to the usage-plan limits. Each upload is still size-limited, validated, and expires from `uploads/` after one day if unprocessed.
- **Adding end-user logins later** (Cognito, an optional extra) means adding an authorizer to the upload API, not redesigning the flow.
