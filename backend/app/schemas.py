
from typing import Literal
from datetime import datetime

from pydantic import BaseModel, EmailStr, Field, ConfigDict


# AUTHENTICATION SCHEMAS

class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(min_length=10, max_length=128)


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class UserResponse(BaseModel):
    id: int
    email: EmailStr
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


# DEVICE SCHEMAS

class DeviceCreate(BaseModel):
    device_uid: str = Field(min_length=5, max_length=100)
    device_name: str = Field(min_length=2, max_length=100)
    platform: Literal["Windows", "Android"]


class DeviceResponse(BaseModel):
    id: int
    device_uid: str
    device_name: str
    platform: str
    status: str
    created_at: datetime
    last_seen: datetime | None

    model_config = ConfigDict(from_attributes=True)


# SECURITY EVENT SCHEMAS

class SecurityEventCreate(BaseModel):
    device_id: int
    event_type: str
    severity: Literal["low", "medium", "high", "critical"]
    description: str | None = None


class SecurityEventResponse(BaseModel):
    id: int
    device_id: int
    event_type: str
    severity: str
    description: str | None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)

class CommandCreate(BaseModel):
    device_id: int
    command_type: Literal["lock", "advanced_protection"]


class CommandResponse(BaseModel):
    id: int
    device_id: int
    command_type: str
    status: str
    created_at: datetime
    expires_at: datetime
    completed_at: datetime | None

    model_config = ConfigDict(from_attributes=True)

class CommandAcknowledge(BaseModel):
    status: Literal["completed", "failed"]