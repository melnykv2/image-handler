# Vendored upstream code

| | |
|---|---|
| Repository | https://github.com/aws-solutions/dynamic-image-transformation-for-amazon-cloudfront |
| Tag | v8.1.3 |
| Commit | a9e664ccb1ce3c5c25ad09ff4246cf54ca1adc67 |
| Vendored on | 2026-12-04 |
| License | Apache-2.0 (see LICENSE and NOTICE in this folder) |

## What was copied

- `source/image-handler/`  → `image-handler/`
- `source/solution-utils/` → `solution-utils/` (imported by image-handler via `../solution-utils`)

Nothing else from upstream is used. In particular, the CDK infrastructure (`source/constructs/`)
is NOT used; all infrastructure is defined in `terragrunt/`.

## Local modifications

None. The vendored code is identical to the upstream tag.

## How to update

1. `git clone --depth 1 --branch <new-tag> <repository> /tmp/dit`
2. Replace both folders with the new versions.
3. Update the tag, commit and date above.
4. Run the upstream tests and review `git diff` before committing.
