from datetime import datetime, timezone
import os
from pathlib import Path
from typing import Any

try:
    import firebase_admin
    from firebase_admin import credentials, messaging
except ImportError:  # pragma: no cover - keeps local API usable before deps install.
    firebase_admin = None
    credentials = None
    messaging = None


_initialized = False


def _service_account_path() -> Path | None:
    configured = (
        os.getenv("FIREBASE_SERVICE_ACCOUNT")
        or os.getenv("FIREBASE_CREDENTIALS_PATH")
        or os.getenv("GOOGLE_APPLICATION_CREDENTIALS")
    )
    candidates = [
        configured,
        "firebase-service-account.json",
        "firebase-service-account.json.json",
    ]
    for candidate in candidates:
        if not candidate:
            continue
        path = Path(candidate)
        if not path.is_absolute():
            path = Path(__file__).resolve().parent / path
        if path.exists():
            return path
    return None


def initialize_firebase() -> bool:
    global _initialized
    if _initialized:
        return True
    if firebase_admin is None or credentials is None:
        return False
    if firebase_admin._apps:
        _initialized = True
        return True

    path = _service_account_path()
    if path is None:
        return False

    firebase_admin.initialize_app(credentials.Certificate(str(path)))
    _initialized = True
    return True


def send_push(tokens: list[str], title: str, body: str, data: dict[str, Any] | None = None) -> dict[str, Any]:
    if not tokens:
        return {"sent": 0, "failed": 0, "disabled": False, "reason": "no_tokens"}
    if not initialize_firebase() or messaging is None:
        return {
            "sent": 0,
            "failed": len(tokens),
            "disabled": True,
            "reason": "firebase_not_initialized",
        }

    message_data = {key: str(value) for key, value in (data or {}).items()}
    sent = 0
    failed = 0
    invalid_tokens: list[str] = []
    last_error: str | None = None

    for token in tokens:
        try:
            message = messaging.Message(
                notification=messaging.Notification(title=title, body=body),
                data=message_data,
                android=messaging.AndroidConfig(
                    priority="high",
                    notification=messaging.AndroidNotification(
                        channel_id="price_alerts",
                        priority="high",
                        default_sound=True,
                    ),
                ),
                token=token,
            )
            messaging.send(message)
            sent += 1
        except Exception as error:
            failed += 1
            invalid_tokens.append(token)
            last_error = str(error)

    return {
        "sent": sent,
        "failed": failed,
        "invalid_tokens": invalid_tokens,
        "sent_at": datetime.now(timezone.utc).isoformat(),
        "last_error": last_error,
    }
