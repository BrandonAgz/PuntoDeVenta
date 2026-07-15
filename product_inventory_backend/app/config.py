import os
from pathlib import Path

from dotenv import load_dotenv


BASE_DIR = Path(__file__).resolve().parent.parent

load_dotenv(BASE_DIR / ".env")

MONGODB_URI = os.getenv("MONGODB_URI")

MONGODB_DATABASE = os.getenv(
    "MONGODB_DATABASE",
    "inventory_db",
)

FIREBASE_CREDENTIALS = os.getenv(
    "FIREBASE_CREDENTIALS",
    str(BASE_DIR / "serviceAccountKey.json"),
)

if not MONGODB_URI:
    raise RuntimeError(
        "No se encontró MONGODB_URI en el archivo .env"
    )

firebase_path = Path(FIREBASE_CREDENTIALS)

if not firebase_path.is_absolute():
    firebase_path = BASE_DIR / firebase_path

FIREBASE_CREDENTIALS = str(firebase_path)