import json
import logging
import os
from datetime import UTC, datetime
from urllib.parse import unquote_plus

import boto3
from botocore.exceptions import ClientError
from validation import HEADER_BYTES, IMAGE_TYPES, detect_image_type

logger = logging.getLogger()
logger.setLevel(logging.INFO)

BUCKET_NAME = os.environ["BUCKET_NAME"]
UPLOADS_PREFIX = os.environ.get("UPLOADS_PREFIX", "uploads/")
ORIGINALS_PREFIX = os.environ.get("ORIGINALS_PREFIX", "originals/")
MAX_BYTES = int(os.environ.get("MAX_UPLOAD_BYTES", str(10 * 1024 * 1024)))

s3 = boto3.client("s3")
table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])

NOT_FOUND_CODES = {"404", "NoSuchKey", "NotFound"}


def handler(event, context):
    failures = []
    for message in event["Records"]:
        try:
            process_message(message)
        except Exception:
            logger.exception("Failed to process message %s", message["messageId"])
            failures.append({"itemIdentifier": message["messageId"]})
    return {"batchItemFailures": failures}


def process_message(message):
    body = json.loads(message["body"])
    if body.get("Event") == "s3:TestEvent":
        logger.info("Ignoring S3 test event")
        return
    for record in body.get("Records", []):
        key = unquote_plus(record["s3"]["object"]["key"])
        process_object(key, event_time=record["eventTime"])


def process_object(key, event_time):
    if not key.startswith(UPLOADS_PREFIX):
        logger.warning("Ignoring object outside %s: %s", UPLOADS_PREFIX, key)
        return

    try:
        head = s3.head_object(Bucket=BUCKET_NAME, Key=key)
    except ClientError as err:
        if err.response["Error"]["Code"] in NOT_FOUND_CODES:
            logger.info("Object already gone (processed earlier): %s", key)
            return
        raise

    size = head["ContentLength"]
    if size == 0 or size > MAX_BYTES:
        reject(key, f"size {size} bytes outside 1..{MAX_BYTES}")
        return

    header = s3.get_object(
        Bucket=BUCKET_NAME, Key=key, Range=f"bytes=0-{HEADER_BYTES - 1}"
    )["Body"].read()
    image_type = detect_image_type(header)
    if image_type is None:
        reject(key, "content is not a JPEG, PNG, GIF or WebP image")
        return

    content_type, extension = IMAGE_TYPES[image_type]
    name = key.removeprefix(UPLOADS_PREFIX).rsplit(".", 1)[0]
    original_key = f"{ORIGINALS_PREFIX}{name}.{extension}"

    s3.copy_object(
        Bucket=BUCKET_NAME,
        Key=original_key,
        CopySource={"Bucket": BUCKET_NAME, "Key": key},
        ContentType=content_type,
        MetadataDirective="REPLACE",
    )

    try:
        table.put_item(
            Item={
                "image_key": original_key,
                "source_key": key,
                "content_type": content_type,
                "size_bytes": size,
                "uploaded_at": event_time,
                "processed_at": datetime.now(UTC).isoformat(),
            },
            ConditionExpression="attribute_not_exists(image_key)",
        )
    except ClientError as err:
        if err.response["Error"]["Code"] != "ConditionalCheckFailedException":
            raise
        logger.info("Metadata already recorded for %s", original_key)

    s3.delete_object(Bucket=BUCKET_NAME, Key=key)
    logger.info(
        "Processed %s -> %s (%s, %d bytes)", key, original_key, content_type, size
    )


def reject(key, reason):
    logger.warning("Rejected %s: %s", key, reason)
    s3.delete_object(Bucket=BUCKET_NAME, Key=key)
