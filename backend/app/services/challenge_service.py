import base64
import json
import uuid
from datetime import datetime, timezone

from redis.asyncio import Redis

from app.services.auth_service import CHALLENGE_TTL_SECONDS


class ChallengeService:
    PREFIX = "auth:challenge:"

    def __init__(self, redis: Redis):
        self.redis = redis

    async def create(
        self,
        device_id: uuid.UUID,
        challenge_id: uuid.UUID,
        challenge: bytes,
        expires_at: datetime,
    ) -> None:
        key = f"{self.PREFIX}{challenge_id}"

        payload = {
            "device_id": str(device_id),
            "challenge": base64.b64encode(challenge).decode("ascii"),
            "expires_at": expires_at.isoformat(),
        }

        await self.redis.set(
            key,
            json.dumps(payload),
            ex=CHALLENGE_TTL_SECONDS,
        )

    async def consume(
        self,
        challenge_id: uuid.UUID,
    ) -> tuple[uuid.UUID, bytes, datetime] | None:
        key = f"{self.PREFIX}{challenge_id}"

        raw = await self.redis.get(key)

        if raw is None:
            return None

        await self.redis.delete(key)

        payload = json.loads(raw)

        device_id = uuid.UUID(payload["device_id"])
        challenge = base64.b64decode(payload["challenge"])

        expires_at = datetime.fromisoformat(payload["expires_at"])

        if expires_at <= datetime.now(timezone.utc):
            return None

        return device_id, challenge, expires_at