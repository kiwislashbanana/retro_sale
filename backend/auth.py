import base64
import hashlib
import hmac
import json
import os
from datetime import datetime, timedelta, timezone
from typing import Any

from passlib.context import CryptContext

pwd_context = CryptContext(
    schemes=["bcrypt"],
    deprecated="auto"
)

def hash_password(password: str):
    return pwd_context.hash(password)

def verify_password(password: str, hashed_password: str):
    return pwd_context.verify(password, hashed_password)


def _b64encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode((data + padding).encode("ascii"))


def jwt_secret() -> bytes:
    return os.getenv("JWT_SECRET", "retro-finder-local-secret-change-me").encode("utf-8")


def create_access_token(user_id: int, email: str) -> dict[str, Any]:
    expires_at = datetime.now(timezone.utc) + timedelta(hours=12)
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {
        "sub": str(user_id),
        "email": email,
        "exp": int(expires_at.timestamp()),
    }
    signing_input = ".".join(
        [
            _b64encode(json.dumps(header, separators=(",", ":")).encode("utf-8")),
            _b64encode(json.dumps(payload, separators=(",", ":")).encode("utf-8")),
        ]
    )
    signature = hmac.new(jwt_secret(), signing_input.encode("ascii"), hashlib.sha256).digest()
    return {
        "access_token": f"{signing_input}.{_b64encode(signature)}",
        "token_type": "bearer",
        "expires_at": expires_at.isoformat(),
    }


def verify_access_token(token: str) -> dict[str, Any]:
    try:
        header_b64, payload_b64, signature_b64 = token.split(".")
        signing_input = f"{header_b64}.{payload_b64}"
        expected = hmac.new(
            jwt_secret(),
            signing_input.encode("ascii"),
            hashlib.sha256,
        ).digest()
        supplied = _b64decode(signature_b64)
        if not hmac.compare_digest(expected, supplied):
            raise ValueError("Invalid token signature")

        payload = json.loads(_b64decode(payload_b64).decode("utf-8"))
        if int(payload.get("exp", 0)) < int(datetime.now(timezone.utc).timestamp()):
            raise ValueError("Token expired")
        return payload
    except Exception as error:
        raise ValueError("Invalid token") from error
