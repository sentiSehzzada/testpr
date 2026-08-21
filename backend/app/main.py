from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.auth import router as auth_router
from app.routers.messages import router as messages_router
from app.config import get_settings
from app.database import check_database_connection, close_database
from app.redis import check_redis_connection, close_redis
from app.routers.ws import router as ws_router
from app.schemas.health import ComponentHealth, HealthResponse
from app.routers.conversations import router as conversations_router
from app.routers.devices import router as devices_router


settings = get_settings()


@asynccontextmanager
async def lifespan(application: FastAPI):
    await check_database_connection()
    await check_redis_connection()

    yield

    await close_redis()
    await close_database()


app = FastAPI(
    title=settings.app_name,
    version="0.2.0",
    description="Private E2EE family messenger backend",
    docs_url="/docs" if settings.app_env == "development" else None,
    redoc_url="/redoc" if settings.app_env == "development" else None,
    openapi_url="/openapi.json" if settings.app_env == "development" else None,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_allowed_origins,
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(auth_router)
app.include_router(ws_router)
app.include_router(conversations_router)
app.include_router(devices_router)


@app.get("/")
async def root() -> dict[str, str]:
    return {
        "name": settings.app_name,
        "version": "0.2.0",
        "status": "running",
    }


@app.get(
    "/health",
    response_model=HealthResponse,
)
async def health() -> HealthResponse:
    database_health = ComponentHealth(
        status="ok",
        detail="PostgreSQL connection is healthy.",
    )

    redis_health = ComponentHealth(
        status="ok",
        detail="Redis connection is healthy.",
    )

    try:
        await check_database_connection()
    except Exception:
        database_health = ComponentHealth(
            status="error",
            detail="PostgreSQL connection failed.",
        )

    try:
        await check_redis_connection()
    except Exception:
        redis_health = ComponentHealth(
            status="error",
            detail="Redis connection failed.",
        )

    overall_status = (
        "ok"
        if database_health.status == "ok" and redis_health.status == "ok"
        else "degraded"
    )

    return HealthResponse(
        status=overall_status,
        database=database_health,
        redis=redis_health,
    )

app.include_router(messages_router)
