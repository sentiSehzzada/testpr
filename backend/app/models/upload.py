import uuid
from app.models.base import Base
from app.models.enums import UploadStatus
from datetime import datetime
from sqlalchemy import BigInteger, DateTime, Enum, ForeignKey, Integer, LargeBinary, String, UniqueConstraint, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from . import Base

class UploadSession(Base):
    __tablename__ = "upload_sessions"
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),primary_key=True,default=uuid.uuid4)
    owner_device_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),ForeignKey("devices.id",ondelete="RESTRICT"),index=True)
    object_key: Mapped[str] = mapped_column(String(700),unique=True)
    encrypted_size: Mapped[int] = mapped_column(BigInteger)
    chunk_size: Mapped[int] = mapped_column(Integer)
    total_chunks: Mapped[int] = mapped_column(Integer)
    completed_chunks: Mapped[int] = mapped_column(Integer,default=0)
    content_sha256: Mapped[bytes] = mapped_column(LargeBinary)
    status: Mapped[str] = mapped_column(Enum("created","uploading","completed","aborted","expired",name="upload_status"),default="created",index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    completed_at: Mapped[datetime|None] = mapped_column(DateTime(timezone=True))

class UploadChunk(Base):
    __tablename__ = "upload_chunks"
    __table_args__ = (UniqueConstraint("upload_session_id","chunk_index",name="uq_upload_chunk_index"),)
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),primary_key=True,default=uuid.uuid4)
    upload_session_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),ForeignKey("upload_sessions.id",ondelete="CASCADE"),index=True)
    chunk_index: Mapped[int] = mapped_column(Integer)
    chunk_size: Mapped[int] = mapped_column(Integer)
    sha256: Mapped[bytes] = mapped_column(LargeBinary)
    storage_key: Mapped[str] = mapped_column(String(800),unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
