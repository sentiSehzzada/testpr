from redis.asyncio import Redis

from app.config import get_settings


settings = get_settings()

redis_client = Redis.from_url(
    settings.redis_url,
    decode_responses=True,
    health_check_interval=30,
)


async def check_redis_connection() -> None:
    await redis_client.ping()


async def close_redis() -> None:
    await redis_client.aclose()