import uuid
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.device import Device
from app.redis import redis_client
from app.schemas.auth import (
    DeviceChallengeRequest,
    DeviceChallengeResponse,
    DeviceChallengeVerificationRequest,
    DeviceChallengeVerificationResponse,
    DeviceRegistrationRequest,
    DeviceRegistrationResponse,
    PreKeyBundleResponse,
)
from app.services.auth_service import (
    AuthenticationError,
    AuthenticationService,
    DeviceLimitError,
)
from app.services.challenge_service import ChallengeService
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey


router = APIRouter(
    prefix="/v1/auth",
    tags=["authentication"],
)


@router.post(
    "/devices/register",
    response_model=DeviceRegistrationResponse,
    status_code=status.HTTP_201_CREATED,
)
async def register_device(
    request: DeviceRegistrationRequest,
    session: AsyncSession = Depends(get_db),
) -> DeviceRegistrationResponse:
    service = AuthenticationService(session)

    try:
        user, device, count = await service.register_device(request)
    except DeviceLimitError as exc:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=str(exc),
        ) from exc
    except AuthenticationError as exc:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=str(exc),
        ) from exc

    return DeviceRegistrationResponse(
        user_id=user.id,
        device_id=device.id,
        one_time_prekeys_accepted=count,
    )


@router.get(
    "/devices/{device_id}/prekey-bundle",
    response_model=PreKeyBundleResponse,
)
async def get_prekey_bundle(
    device_id: str,
    session: AsyncSession = Depends(get_db),
) -> PreKeyBundleResponse:
    try:
        parsed_device_id = uuid.UUID(device_id)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid device identifier.",
        ) from exc

    service = AuthenticationService(session)

    try:
        bundle = await service.get_prekey_bundle(parsed_device_id)
    except AuthenticationError as exc:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=str(exc),
        ) from exc

    import base64

    return PreKeyBundleResponse(
        device_id=bundle["device_id"],
        registration_id=bundle["registration_id"],
        signed_prekey_id=bundle["signed_prekey_id"],
        kyber_prekey_id=bundle["kyber_prekey_id"],
        identity_public_key=base64.b64encode(
            bundle["identity_public_key"]
        ).decode("ascii"),
        signed_prekey_public=base64.b64encode(
            bundle["signed_prekey_public"]
        ).decode("ascii"),
        signed_prekey_signature=base64.b64encode(
            bundle["signed_prekey_signature"]
        ).decode("ascii"),
        kyber_prekey_public=base64.b64encode(
            bundle["kyber_prekey_public"]
        ).decode("ascii"),
        kyber_prekey_signature=base64.b64encode(
            bundle["kyber_prekey_signature"]
        ).decode("ascii"),
        one_time_prekey_id=bundle["one_time_prekey_id"],
        one_time_prekey_public=(
            base64.b64encode(
                bundle["one_time_prekey_public"]
            ).decode("ascii")
            if bundle["one_time_prekey_public"] is not None
            else None
        ),
    )


@router.post(
    "/devices/challenge",
    response_model=DeviceChallengeResponse,
)
async def create_device_challenge(
    request: DeviceChallengeRequest,
    session: AsyncSession = Depends(get_db),
) -> DeviceChallengeResponse:
    from sqlalchemy import select

    result = await session.execute(
        select(Device).where(
            Device.id == request.device_id,
        )
    )

    device = result.scalar_one_or_none()

    if device is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Device not found.",
        )

    service = AuthenticationService(session)

    challenge_id, challenge, expires_at = service.create_challenge()

    challenge_service = ChallengeService(redis_client)

    await challenge_service.create(
        device_id=device.id,
        challenge_id=challenge_id,
        challenge=challenge,
        expires_at=expires_at,
    )

    return DeviceChallengeResponse(
        challenge_id=challenge_id,
        challenge=challenge,
        expires_at=expires_at.isoformat(),
    )


@router.post(
    "/devices/challenge/verify",
    response_model=DeviceChallengeVerificationResponse,
)
async def verify_device_challenge(
    request: DeviceChallengeVerificationRequest,
    session: AsyncSession = Depends(get_db),
) -> DeviceChallengeVerificationResponse:
    from sqlalchemy import select

    challenge_service = ChallengeService(redis_client)

    stored = await challenge_service.consume(request.challenge_id)

    if stored is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Challenge is invalid or expired.",
        )

    device_id, challenge, _ = stored

    if device_id != request.device_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Challenge does not belong to this device.",
        )

    result = await session.execute(
        select(Device).where(
            Device.id == device_id,
        )
    )

    device = result.scalar_one_or_none()

    if device is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Device not found.",
        )

    try:
        public_key = Ed25519PublicKey.from_public_bytes(
            device.identity_public_key,
        )

        public_key.verify(
            request.signature,
            challenge,
        )

    except (ValueError, InvalidSignature) as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid device signature.",
        ) from exc

    return DeviceChallengeVerificationResponse(
        authenticated=True,
        device_id=device.id,
    )