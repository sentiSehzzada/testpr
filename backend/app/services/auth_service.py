import hashlib
import secrets
import uuid
from datetime import datetime, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.device import Device, OneTimePreKey
from app.models.enums import DeviceStatus, UserStatus
from app.models.user import User
from app.schemas.auth import DeviceRegistrationRequest


CHALLENGE_TTL_SECONDS = 300
MAX_FAMILY_USERS = 8


class AuthenticationError(Exception):
    pass


class DeviceLimitError(Exception):
    pass


class AuthenticationService:
    def __init__(self, session: AsyncSession):
        self.session = session

    async def register_device(
        self,
        request: DeviceRegistrationRequest,
    ) -> tuple[User, Device, int]:
        user_count_result = await self.session.execute(
            select(func.count(User.id)).where(
                User.status == UserStatus.ACTIVE,
            )
        )

        user_count = user_count_result.scalar_one()

        existing_user_result = await self.session.execute(
            select(User).where(User.username == request.username)
        )

        existing_user = existing_user_result.scalar_one_or_none()

        if existing_user is None and user_count >= MAX_FAMILY_USERS:
            raise DeviceLimitError("The private family network has reached its maximum of eight users.")

        if existing_user is not None:
            if existing_user.status != UserStatus.ACTIVE:
                raise AuthenticationError("The requested user account is disabled.")

            user = existing_user
        else:
            user = User(
                display_name=request.display_name,
                username=request.username,
                status=UserStatus.ACTIVE,
            )
            self.session.add(user)
            await self.session.flush()

        existing_device_result = await self.session.execute(
            select(Device).where(
                Device.user_id == user.id,
                Device.status == DeviceStatus.ACTIVE,
            )
        )

        existing_devices = list(existing_device_result.scalars())

        if existing_devices:
            for old_device in existing_devices:
                old_device.status = DeviceStatus.REVOKED
                old_device.revoked_at = datetime.now(timezone.utc)

        device = Device(
            user_id=user.id,
            device_name=request.device_name,
            platform=request.platform,
            app_version=request.app_version,
            registration_id=request.registration_id,
            signed_prekey_id=request.signed_prekey_id,
            identity_public_key=request.identity_public_key,
            signed_prekey_public=request.signed_prekey_public,
            signed_prekey_signature=request.signed_prekey_signature,
            kyber_prekey_id=request.kyber_prekey_id,
            kyber_prekey_public=request.kyber_prekey_public,
            kyber_prekey_signature=request.kyber_prekey_signature,
            status=DeviceStatus.ACTIVE,
            is_primary=True,
        )

        self.session.add(device)
        await self.session.flush()

        for prekey in request.one_time_prekeys:
            self.session.add(
                OneTimePreKey(
                    device_id=device.id,
                    key_id=prekey.key_id,
                    public_key=prekey.public_key,
                    consumed=False,
                )
            )

        await self.session.commit()

        return user, device, len(request.one_time_prekeys)

    async def get_prekey_bundle(
        self,
        device_id: uuid.UUID,
    ) -> dict:
        device_result = await self.session.execute(
            select(Device).where(
                Device.id == device_id,
                Device.status == DeviceStatus.ACTIVE,
            )
        )

        device = device_result.scalar_one_or_none()

        if device is None:
            raise AuthenticationError("Device not found or revoked.")

        prekey_result = await self.session.execute(
            select(OneTimePreKey)
            .where(
                OneTimePreKey.device_id == device_id,
                OneTimePreKey.consumed.is_(False),
            )
            .order_by(OneTimePreKey.created_at.asc())
            .limit(1)
        )

        prekey = prekey_result.scalar_one_or_none()

        if prekey is None:
            prekey_id = None
            prekey_public = None
        else:
            prekey_id = prekey.key_id
            prekey_public = prekey.public_key

        if (
            device.kyber_prekey_id is None
            or device.kyber_prekey_public is None
            or device.kyber_prekey_signature is None
        ):
            raise AuthenticationError(
                "Device does not have complete Kyber pre-key material."
            )

        return {
            "device_id": device.id,
            "registration_id": device.registration_id,
            "signed_prekey_id": device.signed_prekey_id,
            "kyber_prekey_id": device.kyber_prekey_id,
            "identity_public_key": device.identity_public_key,
            "signed_prekey_public": device.signed_prekey_public,
            "signed_prekey_signature": device.signed_prekey_signature,
            "kyber_prekey_public": device.kyber_prekey_public,
            "kyber_prekey_signature": device.kyber_prekey_signature,
            "one_time_prekey_id": prekey_id,
            "one_time_prekey_public": prekey_public,
        }

    async def consume_one_time_prekey(
        self,
        device_id: uuid.UUID,
        key_id: int,
    ) -> bytes:
        result = await self.session.execute(
            select(OneTimePreKey)
            .where(
                OneTimePreKey.device_id == device_id,
                OneTimePreKey.key_id == key_id,
                OneTimePreKey.consumed.is_(False),
            )
            .with_for_update()
        )

        prekey = result.scalar_one_or_none()

        if prekey is None:
            raise AuthenticationError("The requested one-time prekey is unavailable.")

        prekey.consumed = True
        prekey.consumed_at = datetime.now(timezone.utc)

        await self.session.commit()

        return prekey.public_key

    @staticmethod
    def create_challenge() -> tuple[uuid.UUID, bytes, datetime]:
        challenge_id = uuid.uuid4()
        challenge = secrets.token_bytes(32)
        expires_at = datetime.now(timezone.utc) + timedelta(
            seconds=CHALLENGE_TTL_SECONDS
        )

        return challenge_id, challenge, expires_at

    @staticmethod
    def challenge_digest(challenge: bytes) -> bytes:
        return hashlib.sha256(challenge).digest()