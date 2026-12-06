HEADER_BYTES = 12

IMAGE_TYPES = {
    "jpeg": ("image/jpeg", "jpg"),
    "png": ("image/png", "png"),
    "gif": ("image/gif", "gif"),
    "webp": ("image/webp", "webp"),
}


def detect_image_type(header: bytes) -> str | None:
    """Return "jpeg", "png", "gif" or "webp" based on the magic bytes, or None if unknown."""
    if header.startswith(b"\xff\xd8\xff"):
        return "jpeg"
    if header.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if header.startswith((b"GIF87a", b"GIF89a")):
        return "gif"
    if header[0:4] == b"RIFF" and header[8:12] == b"WEBP":
        return "webp"
    return None
