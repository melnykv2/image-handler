import os
import sys

os.environ["AWS_ACCESS_KEY_ID"] = "testing"
os.environ["AWS_SECRET_ACCESS_KEY"] = "testing"
os.environ.pop("AWS_SESSION_TOKEN", None)
os.environ["AWS_DEFAULT_REGION"] = "us-east-1"
os.environ["BUCKET_NAME"] = "test-bucket"
os.environ["TABLE_NAME"] = "test-table"
os.environ["UPLOADS_PREFIX"] = "uploads/"
os.environ["ORIGINALS_PREFIX"] = "originals/"

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
