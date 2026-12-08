from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select

from app.database import get_db
from app.models import Device, User
from app.schemas import DeviceCreate, DeviceResponse
from app.routes.auth import get_current_user

from datetime import datetime, timezone, timedelta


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

    now = datetime.now(timezone.utc)

    for device in devices:
        if device.last_seen is None:
            device.status = "offline"
        else:
            last_seen = device.last_seen

            if last_seen.tzinfo is None:
                last_seen = last_seen.replace(tzinfo=timezone.utc)

            if now - last_seen > timedelta(seconds=30):
                device.status = "offline"
            else:
                device.status = "online"

    db.commit()

    return devices



@router.post("/{device_id}/heartbeat")
def device_heartbeat(
    device_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    device = db.scalar(
        select(Device).where(
            Device.id == device_id,
            Device.user_id == user.id
        )
    )

    if not device:
        raise HTTPException(status_code=404, detail="Device not found")

    from datetime import datetime, timezone

    device.status = "online"
    device.last_seen = datetime.now(timezone.utc)

    db.commit()

    return {
        "message": "Heartbeat received",
        "device_id": device.id,
        "status": device.status,
        "last_seen": device.last_seen
    }
