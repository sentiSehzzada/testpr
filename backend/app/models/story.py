import uuid
from datetime import datetime
from sqlalchemy import DateTime, Enum, ForeignKey, LargeBinary, String, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from . import Base

class Story(Base):
    __tablename__ = "stories"
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),primary_key=True,default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),ForeignKey("users.id",ondelete="CASCADE"),index=True)
    media_type: Mapped[str] = mapped_column(Enum("image","video",name="story_media_type"))
    encrypted_object_key: Mapped[str] = mapped_column(String(800))
    encrypted_metadata: Mapped[bytes] = mapped_column(LargeBinary)
    status: Mapped[str] = mapped_column(Enum("active","expired","deleted",name="story_status"),default="active",index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),index=True)
    user = relationship("User",back_populates="stories")

class StoryView(Base):
    __tablename__ = "story_views"
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),primary_key=True,default=uuid.uuid4)
    story_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),ForeignKey("stories.id",ondelete="CASCADE"),index=True)
    viewer_device_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True),ForeignKey("devices.id",ondelete="CASCADE"),index=True)
    viewed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
