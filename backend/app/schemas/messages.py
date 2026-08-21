from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class MessageSend(BaseModel):
    model_config = ConfigDict(extra="forbid")

    conversation_id: UUID
    sender_device_id: UUID
    recipient_device_id: UUID
    ciphertext_b64: str = Field(min_length=1)
    kind: str = Field(min_length=1, max_length=32)
    envelope_version: int = Field(default=1, ge=1)


class MessageResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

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
    model_config = ConfigDict(extra="forbid")

    message_id: UUID
    status: Literal["delivered", "read"]
