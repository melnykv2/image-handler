"""Smoke test: store a test image, request a resize through CloudFront, check the answer."""

import hashlib
import hmac
import json
import os
import struct
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zlib


def aws(*args, stdin=None):
    command = ["aws", *args]
    return subprocess.run(
        command, input=stdin, check=True, stdout=subprocess.PIPE
    ).stdout


def make_png(width, height):
    """Build a plain PNG without any image library."""

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    rows = (b"\x00" + b"\x20\x80\xc0" * width) * height
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(rows))
        + chunk(b"IEND", b"")
    )


def sign(path, settings):
    """Return the signature query string if the function requires signed URLs (prod)."""
    if settings["ENABLE_SIGNATURE"] != "Yes":
        return ""
    secret = json.loads(
        aws(
            "secretsmanager", "get-secret-value", "--query", "SecretString", "--output", "text",
            "--secret-id", settings["SECRETS_MANAGER"],
        )
    )  # fmt: skip
    key = secret[settings["SECRET_KEY"]].encode()
    return "?signature=" + hmac.new(key, path.encode(), hashlib.sha256).hexdigest()


def fetch(url):
    request = urllib.request.Request(url, headers={"Accept": "image/png"})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return (
                response.status,
                response.headers.get("Content-Type"),
                response.read(),
            )
    except urllib.error.HTTPError as error:
        return error.code, error.headers.get("Content-Type"), error.read()


def check(status, content_type, body):
    """Return a list of problems; an empty list means success."""
    if status != 200:
        return [f"status {status}, expected 200: {body[:200]!r}"]
    if content_type != "image/png":
        return [f"content type {content_type}, expected image/png"]
    size = struct.unpack(">II", body[16:24])
    return [] if size == (300, 200) else [f"size {size}, expected (300, 200)"]


def main():
    function = f"image-handler-{os.environ['ENVIRONMENT']}"
    settings = json.loads(
        aws(
            "lambda", "get-function-configuration", "--function-name", function,
            "--qualifier", "live", "--query", "Environment.Variables", "--output", "json",
        )
    )  # fmt: skip

    # A new key for every run, so CloudFront cannot answer from its cache
    key = f"originals/smoke-test-{int(time.time())}.png"
    target = f"s3://{settings['SOURCE_BUCKETS']}/{key}"
    path = f"/fit-in/300x200/{key}"
    aws(
        "s3",
        "cp",
        "-",
        target,
        "--content-type",
        "image/png",
        stdin=make_png(1200, 800),
    )
    try:
        for attempt in range(1, 4):
            problems = check(
                *fetch(
                    f"https://{os.environ['IMAGE_HOST']}{path}{sign(path, settings)}"
                )
            )
            print(f"attempt {attempt}: {problems or 'OK, 200 image/png 300x200'}")
            if not problems:
                return 0
            time.sleep(15)
        return 1
    finally:
        aws("s3", "rm", target)


if __name__ == "__main__":
    sys.exit(main())
