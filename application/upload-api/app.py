import base64
import json
import os
import uuid

import boto3
from botocore.config import Config

ALLOWED_TYPES = {
    "image/jpeg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
    "image/gif": "gif",
}

MAX_BYTES = int(os.environ.get("MAX_UPLOAD_BYTES", str(10 * 1024 * 1024)))
EXPIRES_IN = int(os.environ.get("URL_EXPIRES_SECONDS", "300"))
UPLOADS_PREFIX = os.environ.get("UPLOADS_PREFIX", "uploads/")

s3 = boto3.client("s3", config=Config(signature_version="s3v4"))


def _response(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-type": "application/json"},
        "body": json.dumps(body),
    }


def _parse_body(event):
    body = event.get("body") or "{}"
    if event.get("isBase64Encoded"):
        body = base64.b64decode(body).decode("utf-8")
    payload = json.loads(body)
    if not isinstance(payload, dict):
        raise TypeError("body must be a JSON object")
    return payload


def handler(event, context):
    try:
        payload = _parse_body(event)
    except (ValueError, TypeError, UnicodeDecodeError):
        return _response(400, {"error": "Request body must be a JSON objecct"})

    content_type = payload.get("content_type")
    if content_type not in ALLOWED_TYPES:
        return _response(
            400,
            {
                "error": "Unsupported content_type",
                "allowed": sorted(ALLOWED_TYPES),
            },
        )

    key = f"{UPLOADS_PREFIX}{uuid.uuid4()}.{ALLOWED_TYPES[content_type]}"

    presigned = s3.generate_presigned_post(
        Bucket=os.environ["BUCKET_NAME"],
        Key=key,
        Fields={"Content-Type": content_type},
        Conditions=[
            {"Content-Type": content_type},
            ["content-length-range", 1, MAX_BYTES],
        ],
        ExpiresIn=EXPIRES_IN,
    )

    return _response(
        200,
        {
            "key": key,
            "url": presigned["url"],
            "fields": presigned["fields"],
            "expires_in": EXPIRES_IN,
            "max_bytes": MAX_BYTES,
        },
    )
