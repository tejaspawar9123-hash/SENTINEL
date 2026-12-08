import jwt

from datetime import datetime, timedelta, timezone
from pwdlib import PasswordHash

from app.core.config import settings


password_hash = PasswordHash.recommended()


def hash_password(password: str):
    return password_hash.hash(password)


def verify_password(password: str, hashed_password: str):
    return password_hash.verify(password, hashed_password)


def create_access_token(user_id: int):
    expires = datetime.now(timezone.utc) + timedelta(minutes=30)

    payload = {
        "sub": str(user_id),
        "exp": expires
    }

    return jwt.encode(
        payload,
        settings.secret_key,
        algorithm="HS256"
    )


def verify_access_token(token: str):
    return jwt.decode(
        token,
        settings.secret_key,
        algorithms=["HS256"]
    )