from pathlib import Path

import firebase_admin
from firebase_admin import credentials

from app.config import FIREBASE_CREDENTIALS


def initialize_firebase():
    try:
        return firebase_admin.get_app()

    except ValueError:
        credentials_path = Path(FIREBASE_CREDENTIALS)

        if not credentials_path.exists():
            raise RuntimeError(
                "No se encontró serviceAccountKey.json"
            )

        firebase_credentials = credentials.Certificate(
            str(credentials_path)
        )

        return firebase_admin.initialize_app(
            firebase_credentials
        )