import importlib
import json

import boto3
import pytest
from moto import mock_aws

BUCKET = "test-bucket"
JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 100
PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 100
ZIP = b"PK\x03\x04" + b"\x00" * 100


@pytest.fixture
def aws():
    """Fake S3 bucket + DynamoDB table, and the app module bound to them."""
    with mock_aws():
        s3 = boto3.client("s3", region_name="us-east-1")
        s3.create_bucket(Bucket=BUCKET)
        table = boto3.resource("dynamodb", region_name="us-east-1").create_table(
            TableName="test-table",
            KeySchema=[{"AttributeName": "image_key", "KeyType": "HASH"}],
            AttributeDefinitions=[{"AttributeName": "image_key", "AttributeType": "S"}],
            BillingMode="PAY_PER_REQUEST",
        )
        import app

        importlib.reload(app)  # create app's clients inside the mock
        yield app, s3, table


def message(key, message_id="msg-1"):
    """One SQS message wrapping one S3 ObjectCreated record."""
    s3_event = {
        "Records": [
            {
                "eventTime": "2026-12-06T12:00:00.000Z",
                "s3": {"bucket": {"name": BUCKET}, "object": {"key": key}},
            }
        ]
    }
    return {"messageId": message_id, "body": json.dumps(s3_event)}


def sqs_event(*messages):
    return {"Records": list(messages)}


def keys(s3, prefix):
    return [
        o["Key"]
        for o in s3.list_objects_v2(Bucket=BUCKET, Prefix=prefix).get("Contents", [])
    ]


def test_valid_image_is_moved_and_recorded(aws):
    app, s3, table = aws
    s3.put_object(Bucket=BUCKET, Key="uploads/abc.jpg", Body=JPEG)

    result = app.handler(sqs_event(message("uploads/abc.jpg")), None)

    assert result == {"batchItemFailures": []}
    assert keys(s3, "uploads/") == []
    assert keys(s3, "originals/") == ["originals/abc.jpg"]
    item = table.get_item(Key={"image_key": "originals/abc.jpg"})["Item"]
    assert item["content_type"] == "image/jpeg"
    assert item["size_bytes"] == len(JPEG)
    assert item["source_key"] == "uploads/abc.jpg"


def test_real_type_wins_over_extension(aws):
    app, s3, _ = aws
    s3.put_object(
        Bucket=BUCKET, Key="uploads/abc.jpg", Body=PNG
    )  # PNG pretending to be .jpg

    app.handler(sqs_event(message("uploads/abc.jpg")), None)

    assert keys(s3, "originals/") == ["originals/abc.png"]
    head = s3.head_object(Bucket=BUCKET, Key="originals/abc.png")
    assert head["ContentType"] == "image/png"


@pytest.mark.parametrize("body", [ZIP, b""], ids=["zip-renamed-to-jpg", "empty-file"])
def test_invalid_upload_is_deleted_not_retried(aws, body):
    app, s3, table = aws
    s3.put_object(Bucket=BUCKET, Key="uploads/bad.jpg", Body=body)

    result = app.handler(sqs_event(message("uploads/bad.jpg")), None)

    assert result == {"batchItemFailures": []}  # handled, so no retry
    assert keys(s3, "uploads/") == []
    assert keys(s3, "originals/") == []
    assert table.scan()["Count"] == 0


def test_duplicate_event_is_idempotent(aws):
    app, s3, table = aws
    s3.put_object(Bucket=BUCKET, Key="uploads/abc.jpg", Body=JPEG)
    event = sqs_event(message("uploads/abc.jpg"))

    app.handler(event, None)
    first = table.get_item(Key={"image_key": "originals/abc.jpg"})["Item"]
    result = app.handler(event, None)

    assert result == {"batchItemFailures": []}
    assert table.scan()["Count"] == 1
    assert table.get_item(Key={"image_key": "originals/abc.jpg"})["Item"] == first


def test_partial_batch_failure_reports_only_the_bad_message(aws):
    app, s3, _ = aws
    s3.put_object(Bucket=BUCKET, Key="uploads/good.jpg", Body=JPEG)
    broken = {"messageId": "msg-broken", "body": "this is not json"}

    result = app.handler(
        sqs_event(message("uploads/good.jpg", "msg-good"), broken), None
    )

    assert result == {"batchItemFailures": [{"itemIdentifier": "msg-broken"}]}
    assert keys(s3, "originals/") == ["originals/good.jpg"]


def test_s3_test_event_is_ignored(aws):
    app, _, _ = aws
    test_event = {
        "messageId": "msg-test",
        "body": json.dumps({"Event": "s3:TestEvent"}),
    }

    assert app.handler(sqs_event(test_event), None) == {"batchItemFailures": []}


def test_url_encoded_key_is_decoded(aws):
    app, s3, _ = aws
    s3.put_object(Bucket=BUCKET, Key="uploads/my cat.jpg", Body=JPEG)

    app.handler(sqs_event(message("uploads/my+cat.jpg")), None)

    assert keys(s3, "originals/") == ["originals/my cat.jpg"]
