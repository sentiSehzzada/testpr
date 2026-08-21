import base64
import uuid

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models import Device, User
from app.schemas.auth import (
    DeviceRegistrationRequest,
    DeviceRegistrationResponse,
    PreKeyBundleResponse,
)

router = APIRouter(
    prefix="/v1/devices",
    tags=["devices"],
)


@router.get(
    "/{device_id}/prekey-bundle",
    response_model=PreKeyBundleResponse,
)
async def get_prekey_bundle(
    device_id: uuid.UUID,
    session: AsyncSession = Depends(get_db),
) -> PreKeyBundleResponse:
    result = await session.execute(
        select(Device).where(
            Device.id == device_id,
            Device.status == "active",
        )
    )

    device = result.scalar_one_or_none()

    if device is None:
        raise HTTPException(
            status_code=404,
            detail="Device not found",
        )

    return PreKeyBundleResponse(
        device_id=device.id,
        identity_public_key=device.identity_public_key,
        signed_prekey_public=device.signed_prekey_public,
        signed_prekey_signature=device.signed_prekey_signature,
        one_time_prekey_id=None,
        one_time_prekey_public=None,
    )


@router.get("/family")
async def family(
    session: AsyncSession = Depends(get_db),
):
    result = await session.execute(
        select(Device, User)
        .join(User, User.id == Device.user_id)
        .where(
            Device.status == "active",
            User.status == "active",
        )
    )

    return [
        {
            "device_id": str(device.id),
            "user_id": str(user.id),
            "username": user.username,
            "display_name": user.display_name,
            "device_name": device.device_name,
        }
        for device, user in result.all()
    ]
