# When to invalidate the CloudFront cache

**Short answer: almost never.**

**What the cache key contains** (`cloudfront-image` module):
- the path,
- the `Accept` header, normalized by the CloudFront Function to either `image/webp` or empty,
- the allowed query parameters (`signature`, `expires`, `format`, `fit`, `width`, `height`, `rotate`, `flip`, `flop`, `grayscale`, sorted).

Successful responses are cached for 1 day by default (up to 1 year if the origin says so). Errors are cached for 10 seconds.

**Why invalidations are rarely needed:**
- **Uploaded images are never overwritten.** The upload API chooses a new `uploads/<uuid>` key for every upload, so every image has its own URLs for its whole life.
- **A transformation is part of the URL.** "The same URL" always means "the same image, transformed the same way".

**Invalidations cost money:** the first 1,000 paths per month are free, then $0.005 per path. A wildcard (`/*`) counts as one path.

## When an invalidation is not needed

| Situation | Why not |
|---|---|
| A new image is uploaded | New UUID, new URLs. Nothing old is cached. |
| A new release of the image handler | It produces the same output for the same URL. New behaviour (e.g. better compression) reaches old URLs within the TTL. |
| A release is rolled back | Responses produced by the bad version are only a concern if they were wrong. See the table below. |
| Origin errors (`5xx`) | Error responses are cached for 10 s only. |
| A cache or origin request policy changes | A different policy produces a different cache key, so old entries simply aren't used. |
| The infrastructure is rebuilt (new distribution) | A new distribution starts with an empty cache. |

## When an invalidation is necessary

| Scenario | What to invalidate |
|---|---|
| **A release produced wrong images** that were cached (wrong colours, crops, broken output), and the fixed version is live | `/*`, so all variants are produced again by the fixed code |
| **An image must be removed now** (legal request, personal data): the original is deleted, but its cached variants would remain for up to a day | That image's variants. CloudFront wildcards only work at the **end** of a path, so `/*/originals/<id>.jpg` isn't possible: list the known variant paths, or use `/*`. |
| **The behaviour for the same URL changes on purpose,** e.g. `AUTO_WEBP` switched on: the cache key (normalized `Accept`) stays the same, so old JPEG responses would keep being served | `/*` |
| **The URL-signing key was leaked and has been rotated** | `/*`. Otherwise responses for URLs signed with the old key stay available from the cache for up to a day. |

## How

```bash
cd terragrunt/environments/<env>/cloudfront
DIST=$(terragrunt output -raw distribution_id)
aws cloudfront create-invalidation --distribution-id "$DIST" --paths "/*"
aws cloudfront wait invalidation-completed --distribution-id "$DIST" --id <invalidation-id>
```

This is an **operational, manual step** done in response to one of the scenarios above. It's deliberately **not** part of the release pipeline: invalidating on every release would empty the cache for no reason, raise Lambda and API costs, and slow down the first requests after each release.
