import pytest
from validation import detect_image_type


@pytest.mark.parametrize(
    ("header", "expected"),
    [
        (b"\xff\xd8\xff\xe0" + b"\x00" * 8, "jpeg"),
        (b"\x89PNG\r\n\x1a\n" + b"\x00" * 4, "png"),
        (b"GIF89a" + b"\x00" * 6, "gif"),
        (b"GIF87a" + b"\x00" * 6, "gif"),
        (b"RIFF\x24\x00\x00\x00WEBP", "webp"),
    ],
)
def test_detects_real_image_types(header, expected):
    assert detect_image_type(header) == expected


@pytest.mark.parametrize(
    "header",
    [
        b"PK\x03\x04" + b"\x00" * 8,  # ZIP renamed to .jpg
        b"%PDF-1.7\n" + b"\x00" * 3,  # PDF
        b"<svg xmlns=",  # SVG: text, not allowed
        b"RIFF\x24\x00\x00\x00WAVE",  # RIFF, but audio (WAV), not WebP
        b"\xff\xd8",  # truncated JPEG signature
        b"",  # empty file
    ],
)
def test_rejects_non_images(header):
    assert detect_image_type(header) is None
