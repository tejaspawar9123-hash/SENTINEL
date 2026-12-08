from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select

from app.database import get_db
from app.models import Device, User
from app.schemas import DeviceCreate, DeviceResponse
from app.routes.auth import get_current_user


router = APIRouter(prefix="/devices", tags=["Devices"])


@router.post("/register", response_model=DeviceResponse)
def register_device(
    data: DeviceCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):

    existing = db.scalar(
        select(Device).where(Device.device_uid == data.device_uid)
    )

    if existing:
        raise HTTPException(status_code=409, detail="Device already registered")

    device = Device(
        user_id=user.id,
        device_uid=data.device_uid,
        device_name=data.device_name,
        platform=data.platform
    )

    db.add(device)
    db.commit()
    db.refresh(device)

    return device


@router.get("/", response_model=list[DeviceResponse])
def get_devices(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):

    devices = db.scalars(
        select(Device).where(Device.user_id == user.id)
    ).all()

    return devices