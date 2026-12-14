# Deploy and test

How to bring up both environments, test the service end to end, and remove them again. Bootstrap must already exist (see the README, *Setup from scratch*).

## Deploy

1. **Open the repo** and check the AWS account:
   ```bash
   cd image-handler && git switch main && git pull
   aws sts get-caller-identity --query Arn --output text
   ```
2. **Make sure both CNAMEs are absent.** Otherwise, CloudFront fails with `CNAMEAlreadyExists`.
   ```bash
   dig +short CNAME img.vadymthebest.com @dns1.namecheaphosting.com       # empty
   dig +short CNAME img-dev.vadymthebest.com @dns1.namecheaphosting.com   # empty
   ```
3. **Deploy dev:**
   ```bash
   cd terragrunt/environments/dev && terragrunt run --all apply
   ```
4. **Deploy prod:**
   ```bash
   cd ../prod && terragrunt run --all apply
   ```
5. **Get the CloudFront addresses:**
   ```bash
   (cd ../dev/cloudfront && terragrunt output -raw distribution_domain_name); echo
   (cd cloudfront && terragrunt output -raw distribution_domain_name); echo
   ```
6. **Add two CNAMEs at Namecheap** (TTL 300): `img-dev` → dev's address, `img` → prod's address. Check them with the commands from step 2.
7. **Confirm both SNS subscription emails.** One "OK" email per alarm follows. That's expected after a rebuild.

## Test in dev

8. **Get the upload URL and API key:**
   ```bash
   cd terragrunt/environments/dev
   URL=$(cd rest-api-upload && terragrunt output -raw invoke_url)
   KEY=$(aws apigateway get-api-keys --name-query image-handler-upload-dev-clients --include-values --query 'items[0].value' --output text)
   ```
9. **Request an upload permission** (a presigned POST: one key, JPEG/PNG/WebP/GIF, ≤ 10 MB, valid 5 min):
   ```bash
   P=presign.json
   curl -s -X POST "$URL/upload" -H "x-api-key: $KEY" -H "Content-Type: application/json" -d '{"content_type": "image/jpeg"}' > "$P"
   ```
10. **Upload an image within 5 minutes.** Expected: `204`.
    ```bash
    FORM=(); for k in $(jq -r '.fields | keys[]' "$P"); do FORM+=(--form-string "$k=$(jq -r --arg k "$k" '.fields[$k]' "$P")"); done
    curl -s -w "\n%{http_code}\n" "${FORM[@]}" -F "file=@photo.jpg;type=image/jpeg" "$(jq -r .url "$P")"
    ```
11. **Check that the processor moved it to `originals/`** (about 1 s):
    ```bash
    ID=$(jq -r .key "$P" | sed 's#^uploads/#originals/#')
    aws s3 ls "s3://image-handler-images-dev-<account-id>/$ID"
    ```
12. **Request transformed images:**
    ```bash
    curl -s -o resized.jpg   "https://img-dev.vadymthebest.com/fit-in/300x200/$ID"                      # fit inside 300×200
    curl -s -o cropped.jpg   "https://img-dev.vadymthebest.com/300x200/$ID"                             # crop to exactly 300×200
    curl -s -o grayscale.jpg "https://img-dev.vadymthebest.com/fit-in/300x200/filters:grayscale()/$ID"
    ```
    Other examples:
    - `-300x200` (mirrored)
    - `10x10:410x310` (manual crop)
    - `filters:blur(5)`
    - `filters:rotate(90)`
    - `filters:quality(40)`
    - `filters:format(png)`

    With `Accept: image/webp`, the response is WebP. A repeated request returns `x-cache: Hit from cloudfront`.

## Test in prod (signed URLs)

13. **Repeat steps 8–11** with `environments/prod`, `image-handler-upload-prod-clients` and `image-handler-images-prod-<account-id>`.
14. **Request a signed image.** Expected: `200`.
    ```bash
    SIGNKEY=$(aws secretsmanager get-secret-value --secret-id image-handler-signing-key-prod --query SecretString --output text | jq -r '."signing-key"')
    IMGPATH="/fit-in/300x200/$ID"
    SIG=$(printf '%s' "$IMGPATH" | openssl dgst -sha256 -hmac "$SIGNKEY" -hex | awk '{print $NF}')
    curl -s -o prod.jpg -w "%{http_code}\n" "https://img.vadymthebest.com$IMGPATH?signature=$SIG"
    ```
    - Without `?signature=`: `400`.
    - With a signature made for another path: `403`.

| Response | Meaning |
|---|---|
| `403 Forbidden` from the upload API | missing or wrong API key |
| `400` from S3 on upload | permission expired, wrong type, or `EntityTooLarge` (> 10 MB) |
| `404 NoSuchKey` | wrong image ID, or the processor rejected the file (not a real image) |

## Clean up

15. **Delete both CNAMEs** at Namecheap.
16. **Destroy dev:**
    ```bash
    cd terragrunt/environments/dev && terragrunt run --all destroy
    ```
17. **Destroy prod.** It's protected on purpose.
    1. On a throwaway branch, set `force_destroy = true`, `dynamodb_deletion_protection_enabled = false` and `secret_recovery_window_days = 0` in `environments/prod/env.hcl`.
    2. In `environments/prod`, run `terragrunt run --all apply`, then `terragrunt run --all destroy`.
    3. Run `git switch -f main && git branch -D <branch>`, so `main` keeps the protections.
