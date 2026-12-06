import base64
import json

import app
import pytest


def make_event(body, base64_encoded=False):
    """Build a minimal API Gateway proxy event."""
    raw = body if isinstance(body, str) else json.dumps(body)
    if base64_encoded:
        raw = base64.b64encode(raw.encode()).decode()
    return {"body": raw, "isBase64Encoded": base64_encoded}


def decode_policy(fields):
    """The presigned POST policy is base64-encoded JSON: decode it to inspect the conditions."""
    return json.loads(base64.b64decode(fields["policy"]))


def test_valid_request_returns_presigned_post():
    response = app.handler(make_event({"content_type": "image/jpeg"}), None)

    assert response["statusCode"] == 200
    body = json.loads(response["body"])
    assert body["key"].startswith("uploads/")
    assert body["key"].endswith(".jpg")
    assert body["fields"]["key"] == body["key"]
    assert body["fields"]["Content-Type"] == "image/jpeg"
    assert "test-bucket" in body["url"]


def test_policy_enforces_size_and_content_type():
    response = app.handler(make_event({"content_type": "image/png"}), None)
    conditions = decode_policy(json.loads(response["body"])["fields"])["conditions"]

    assert ["content-length-range", 1, app.MAX_BYTES] in conditions
    assert {"Content-Type": "image/png"} in conditions


def test_keys_are_unique():
    keys = {
        json.loads(
            app.handler(make_event({"content_type": "image/gif"}), None)["body"]
        )["key"]
        for _ in range(20)
    }
    assert len(keys) == 20


def test_base64_encoded_body_is_accepted():
    event = make_event({"content_type": "image/webp"}, base64_encoded=True)
    assert app.handler(event, None)["statusCode"] == 200


@pytest.mark.parametrize(
    "body",
    [
        {"content_type": "application/zip"},
        {"content_type": "image/svg+xml"},
        {},
        "not json at all",
        [1, 2, 3],
    ],
)
def test_invalid_requests_return_400(body):
    response = app.handler(make_event(body), None)
    assert response["statusCode"] == 400
    assert "error" in json.loads(response["body"])


def test_presigned_post_uses_sigv4():
    response = app.handler(make_event({"content_type": "image/jpeg"}), None)
    fields = json.loads(response["body"])["fields"]

    assert fields["x-amz-algorithm"] == "AWS4-HMAC-SHA256"
    assert "signature" not in fields
