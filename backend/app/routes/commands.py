
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select, update

from app.database import get_db
from app.models import Command, Device, User
from app.schemas import CommandCreate, CommandResponse, CommandAcknowledge
from app.routes.auth import get_current_user


router = APIRouter(prefix="/commands", tags=["Commands"])


@router.post("/", response_model=CommandResponse)
def create_command(
    data: CommandCreate,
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
        raise HTTPException(status_code=404, detail="Device not found")

    command = Command(
        user_id=user.id,
        device_id=device.id,
        command_type=data.command_type,
        expires_at=datetime.now(timezone.utc) + timedelta(minutes=5)
    )

    db.add(command)
    db.commit()
    db.refresh(command)

    return command


@router.get("/", response_model=list[CommandResponse])
def get_commands(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    return db.scalars(
        select(Command)
        .where(Command.user_id == user.id)
        .order_by(Command.created_at.desc())
    ).all()


@router.get(
    "/device/{device_id}/pending",
    response_model=list[CommandResponse]
)
def get_pending_commands(
    device_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    device = db.scalar(
        select(Device).where(
            Device.id == device_id,
            Device.user_id == user.id,
            Device.platform == "Windows"
        )
    )

    if not device:
        raise HTTPException(status_code=404, detail="Windows device not found")

    now = datetime.now(timezone.utc)

    commands = db.scalars(
        select(Command).where(
            Command.device_id == device_id,
            Command.user_id == user.id,
            Command.status == "pending"
        ).order_by(Command.created_at.asc())
    ).all()

    valid_commands = []

    for command in commands:
        expiry = command.expires_at

        if expiry.tzinfo is None:
            expiry = expiry.replace(tzinfo=timezone.utc)

        if expiry <= now:
            command.status = "expired"
        else:
            valid_commands.append(command)

    db.commit()
    return valid_commands


# Claim exactly one pending command
@router.post(
    "/device/{device_id}/claim",
    response_model=CommandResponse | None
)
def claim_command(
    device_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    device = db.scalar(
        select(Device).where(
            Device.id == device_id,
            Device.user_id == user.id,
            Device.platform == "Windows"
        )
    )

    if not device:
        raise HTTPException(status_code=404, detail="Windows device not found")

    now = datetime.now(timezone.utc)

    # Expire old pending commands
    db.execute(
        update(Command)
        .where(
            Command.device_id == device_id,
            Command.user_id == user.id,
            Command.status == "pending",
            Command.expires_at <= now
        )
        .values(status="expired")
    )

    # Lock one available command so another listener cannot claim it
    command = db.scalar(
        select(Command)
        .where(
            Command.device_id == device_id,
            Command.user_id == user.id,
            Command.status == "pending",
            Command.expires_at > now
        )
        .order_by(Command.created_at.asc())
        .limit(1)
        .with_for_update(skip_locked=True)
    )

    if not command:
        db.commit()
        return None

    command.status = "claimed"

    db.commit()
    db.refresh(command)

    return command


# Acknowledge a claimed command
@router.post(
    "/{command_id}/acknowledge",
    response_model=CommandResponse
)
def acknowledge_command(
    command_id: int,
    data: CommandAcknowledge,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    command = db.scalar(
        select(Command).where(
            Command.id == command_id,
            Command.user_id == user.id
        )
    )

    if not command:
        raise HTTPException(status_code=404, detail="Command not found")

    if command.status != "claimed":
        raise HTTPException(
            status_code=400,
            detail="Only claimed commands can be acknowledged"
        )

    command.status = data.status
    command.completed_at = datetime.now(timezone.utc)

    db.commit()
    db.refresh(command)

    return command
