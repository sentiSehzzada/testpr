from __future__ import annotations

from uuid import UUID

import base64

from pydantic import BaseModel, ConfigDict, Field, field_validator


class OneTimePreKeyUpload(BaseModel):
    model_config = ConfigDict(extra="forbid")

    @field_validator("public_key", mode="before")
    @classmethod
    def decode_base64_public_key(cls, value):
        if not isinstance(value, str):
            return value
        try:
            return base64.b64decode(value, validate=True)
        except (ValueError, TypeError):
            raise ValueError("Invalid Base64-encoded public key")

    key_id: int = Field(
        ge=1,
        le=2_147_483_647,
    )

    public_key: bytes = Field(
        min_length=32,
        max_length=128,
    )


class DeviceRegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    @field_validator(
        "identity_public_key",
        "signed_prekey_public",
        "signed_prekey_signature",
        "kyber_prekey_public",
        "kyber_prekey_signature",
        mode="before",
    )
    @classmethod
    def decode_base64_bytes(cls, value):
        if not isinstance(value, str):
            return value
        try:
            return base64.b64decode(value, validate=True)
        except (ValueError, TypeError):
            raise ValueError("Invalid Base64-encoded key data")

    display_name: str = Field(
        min_length=1,
        max_length=80,
    )

    username: str = Field(
        min_length=3,
        max_length=64,
        pattern=r"^[a-zA-Z0-9_.-]+$",
    )

    device_name: str = Field(
        min_length=1,
        max_length=100,
    )

    platform: str = Field(
        min_length=1,
        max_length=32,
    )

    app_version: str = Field(
        min_length=1,
        max_length=32,
    )

    registration_id: int = Field(
        ge=1,
        le=2_147_483_647,
    )

    signed_prekey_id: int = Field(
        ge=1,
        le=2_147_483_647,
    )

    identity_public_key: bytes = Field(
        min_length=32,
        max_length=128,
    )

    signed_prekey_public: bytes = Field(
        min_length=32,
        max_length=128,
    )

    signed_prekey_signature: bytes = Field(
        min_length=32,
        max_length=256,
    )

    kyber_prekey_id: int = Field(
        ge=1,
        le=2_147_483_647,
    )

    kyber_prekey_public: bytes = Field(
        min_length=32,
        max_length=4096,
    )

    kyber_prekey_signature: bytes = Field(
        min_length=32,
        max_length=4096,
    )

    one_time_prekeys: list[OneTimePreKeyUpload] = Field(
        min_length=1,
        max_length=100,
    )


class DeviceRegistrationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    user_id: UUID
    device_id: UUID
    one_time_prekeys_accepted: int


class PreKeyBundleResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    device_id: UUID
    registration_id: int
    signed_prekey_id: int
    kyber_prekey_id: int
    identity_public_key: str
    signed_prekey_public: str
    signed_prekey_signature: str
    kyber_prekey_public: str
    kyber_prekey_signature: str
    one_time_prekey_id: int | None
    one_time_prekey_public: str | None


class DeviceChallengeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    device_id: UUID


class DeviceChallengeResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    challenge_id: UUID
    challenge: bytes
    expires_at: str


class DeviceChallengeVerificationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    challenge_id: UUID
    device_id: UUID

    signature: bytes = Field(
        min_length=32,
        max_length=256,
    )


class DeviceChallengeVerificationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    authenticated: bool
    device_id: UUID