import uuid
from app.models.base import Base
from app.models.enums import MessageDeliveryStatus, MessageKind
from datetime import datetime
from sqlalchemy import DateTime, Enum, ForeignKey, Index, Integer, LargeBinary, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from . import Base

class MessageEnvelope(Base):
    __tablename__ = "message_envelopes"
    __table_args__ = (Index("ix_msg_recipient_status","recipient_device_id","delivery_status"),Index("ix_msg_conversation_time","conversation_id","created_at"))
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    conversation_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("conversations.id",ondelete="CASCADE"))
    sender_device_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("devices.id",ondelete="RESTRICT"))
    recipient_device_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("devices.id",ondelete="RESTRICT"))
    kind: Mapped[str] = mapped_column(Enum("text","media","file","voice_note","system",name="message_kind"))
    delivery_status: Mapped[str] = mapped_column(Enum("queued","delivered","read",name="message_delivery_status"),default="queued",index=True)
    ciphertext: Mapped[bytes] = mapped_column(LargeBinary)
    envelope_version: Mapped[int] = mapped_column(Integer,default=1)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    delivered_at: Mapped[datetime|None] = mapped_column(DateTime(timezone=True))
    read_at: Mapped[datetime|None] = mapped_column(DateTime(timezone=True))
