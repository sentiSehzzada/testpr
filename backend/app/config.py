from functools import lru_cache

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Private Family Messenger"
    app_env: str = "development"
    debug: bool = False

    api_host: str = "0.0.0.0"
    api_port: int = 8000

    postgres_db: str
    postgres_user: str
    postgres_password: str
    postgres_host: str = "postgres"
    postgres_port: int = 5432

    database_url: str

    redis_host: str = "redis"
    redis_port: int = 6379
    redis_password: str
    redis_db: int = 0
    redis_url: str

    minio_endpoint: str
    minio_public_endpoint: str = "http://localhost:9000"
    minio_root_user: str
    minio_root_password: str
    minio_bucket: str = "private-messenger"
    minio_region: str = "us-east-1"
    minio_secure: bool = False

    max_file_size_bytes: int = Field(
        default=2 * 1024 * 1024 * 1024,
        ge=1,
        le=2 * 1024 * 1024 * 1024,
    )

    upload_chunk_size_bytes: int = Field(
        default=5 * 1024 * 1024,
        ge=1024 * 1024,
        le=100 * 1024 * 1024,
    )

    allowed_user_count: int = Field(
        default=3,
        ge=1,
        le=3,
    )

    cors_allowed_origins: list[str] = Field(
        default_factory=list,
    )

    log_level: str = "INFO"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    @field_validator("cors_allowed_origins", mode="before")
    @classmethod
    def parse_cors_origins(cls, value: object) -> list[str]:
        if isinstance(value, str):
            return [
                origin.strip()
                for origin in value.split(",")
                if origin.strip()
            ]

        if isinstance(value, list):
            return value

        return []


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()