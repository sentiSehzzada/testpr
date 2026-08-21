import uuid
from datetime import datetime

from sqlalchemy import (
    Boolean,
    DateTime,
    Enum,
    ForeignKey,
    Integer,
    LargeBinary,
    String,
    func,
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base
from app.models.enums import DeviceStatus


class Device(Base):
    __tablename__ = "devices"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
    )

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    device_name: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
    )

    platform: Mapped[str] = mapped_column(
        String(32),
        nullable=False,
    )

    app_version: Mapped[str] = mapped_column(
        String(32),
        nullable=False,
    )

    registration_id: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
    )

    signed_prekey_id: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
    )

    identity_public_key: Mapped[bytes] = mapped_column(
        LargeBinary,
        nullable=False,
    )

    signed_prekey_public: Mapped[bytes] = mapped_column(
        LargeBinary,
        nullable=False,
    )

    signed_prekey_signature: Mapped[bytes] = mapped_column(
        LargeBinary,
        nullable=False,
    )

    kyber_prekey_id: Mapped[int | None] = mapped_column(
        Integer,
        nullable=True,
    )

    kyber_prekey_public: Mapped[bytes | None] = mapped_column(
        LargeBinary,
        nullable=True,
    )

    kyber_prekey_signature: Mapped[bytes | None] = mapped_column(
        LargeBinary,
        nullable=True,
    )

    status: Mapped[DeviceStatus] = mapped_column(
        Enum(
            DeviceStatus,
            name="device_status",
            native_enum=True,
            values_callable=lambda enum: [item.value for item in enum],
        ),
        nullable=False,
        default=DeviceStatus.ACTIVE,
    )

    is_primary: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
    )

    last_seen_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
    )

    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )

    user: Mapped["User"] = relationship(
        "User",
        back_populates="devices",
    )

    one_time_prekeys: Mapped[list["OneTimePreKey"]] = relationship(
        "OneTimePreKey",
        back_populates="device",
        cascade="all, delete-orphan",
    )


class OneTimePreKey(Base):
    __tablename__ = "one_time_prekeys"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
    )

    device_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("devices.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    key_id: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
    )

    public_key: Mapped[bytes] = mapped_column(
        LargeBinary,
        nullable=False,
    )

    consumed: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        index=True,
    )

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
    )

    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )

    device: Mapped["Device"] = relationship(
        "Device",
        back_populates="one_time_prekeys",
    )