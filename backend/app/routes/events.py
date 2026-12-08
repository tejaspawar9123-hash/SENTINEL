
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select

from app.database import get_db
from app.models import SecurityEvent, Device, User
from app.schemas import SecurityEventCreate, SecurityEventResponse
from app.routes.auth import get_current_user


router = APIRouter(
    prefix="/events",
    tags=["Security Events"]
)


# CREATE SECURITY EVENT
@router.post("/", response_model=SecurityEventResponse)
def create_event(
    data: SecurityEventCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):

    device = db.scalar(
        select(Device).where(
            Device.id == data.device_id,
            Device.user_id == user.id
        )
    )

    if not device:
        raise HTTPException(
            status_code=404,
            detail="Device not found"
        )

    event = SecurityEvent(
        user_id=user.id,
        device_id=device.id,
        event_type=data.event_type,
        severity=data.severity,
        description=data.description
    )

    db.add(event)
    db.commit()
    db.refresh(event)

    return event


# GET SECURITY EVENT HISTORY
@router.get("/", response_model=list[SecurityEventResponse])
def get_events(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):

    events = db.scalars(
        select(SecurityEvent)
        .where(SecurityEvent.user_id == user.id)
        .order_by(SecurityEvent.created_at.desc())
    ).all()

    return events
