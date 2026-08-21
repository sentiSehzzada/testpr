from uuid import UUID
from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field

class DeviceRegistration(BaseModel):
    model_config = ConfigDict(extra="forbid")
    username: str = Field(min_length=1,max_length=64)
    display_name: str = Field(min_length=1,max_length=80)
    device_name: str = Field(min_length=1,max_length=100)
    platform: str = Field(min_length=1,max_length=32)
    app_version: str = Field(min_length=1,max_length=32)
    registration_id: int = Field(ge=1,le=2147483647)
    identity_public_key_b64: str = Field(min_length=16,max_length=1000)
    signed_prekey_id: int = Field(ge=0)
    signed_prekey_public_b64: str = Field(min_length=16,max_length=1000)
    signed_prekey_signature_b64: str = Field(min_length=16,max_length=2000)

class DeviceResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    user_id: UUID
    username: str
    display_name: str
    device_name: str
    platform: str
    app_version: str
    registration_id: int
    identity_public_key_b64: str
    signed_prekey_id: int
    signed_prekey_public_b64: str
    signed_prekey_signature_b64: str

class PreKeyBundle(BaseModel):
    model_config = ConfigDict(extra="forbid")
    device_id: UUID
    username: str
    registration_id: int
    identity_public_key_b64: str
    signed_prekey_id: int
    signed_prekey_public_b64: str
    signed_prekey_signature_b64: str

class MessageSend(BaseModel):
    model_config = ConfigDict(extra="forbid")
    conversation_id: UUID
    sender_device_id: UUID
    recipient_device_id: UUID
    kind: str = Field(pattern="^(text|media|file|voice_note|system)$")
    ciphertext_b64: str = Field(min_length=1,max_length=20_000_000)
    envelope_version: int = Field(default=1,ge=1,le=100)

class MessageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    conversation_id: UUID
    recipient_device_id: UUID
    sender_device_id: UUID
    kind: str
    delivery_status: str
    ciphertext_b64: str
    envelope_version: int
    created_at: datetime

class Ack(BaseModel):
    message_id: UUID
    status: str = Field(pattern="^(delivered|read)$")

class UploadCreate(BaseModel):
    owner_device_id: UUID
    encrypted_size: int = Field(gt=0,le=2_147_483_648+5_000_000)
    total_chunks: int = Field(gt=0,le=500)
    content_sha256_b64: str = Field(min_length=40,max_length=100)

class UploadCreated(BaseModel):
    upload_id: UUID
    chunk_size: int
    total_chunks: int
    expires_at: datetime

class UploadComplete(BaseModel):
    content_sha256_b64: str = Field(min_length=40,max_length=100)

class StoryCreate(BaseModel):
    user_id: UUID
    media_type: str = Field(pattern="^(image|video)$")
    encrypted_object_key: str = Field(min_length=1,max_length=800)
    encrypted_metadata_b64: str = Field(min_length=1,max_length=10000)

class StoryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    user_id: UUID
    media_type: str
    encrypted_object_key: str
    encrypted_metadata_b64: str
    status: str
    created_at: datetime
    expires_at: datetime
