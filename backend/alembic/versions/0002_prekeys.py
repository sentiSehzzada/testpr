"""Add one-time prekeys.

Revision ID: 0002_prekeys
Revises: 0001_initial
Create Date: 2026-08-20
"""

from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0002_prekeys"
down_revision: str | Sequence[str] | None = "0001_initial"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "one_time_prekeys",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            primary_key=True,
            nullable=False,
        ),
        sa.Column(
            "device_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("devices.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "key_id",
            sa.Integer(),
            nullable=False,
        ),
        sa.Column(
            "public_key",
            sa.LargeBinary(),
            nullable=False,
        ),
        sa.Column(
            "consumed",
            sa.Boolean(),
            nullable=False,
            server_default=sa.text("false"),
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("CURRENT_TIMESTAMP"),
        ),
        sa.Column(
            "consumed_at",
            sa.DateTime(timezone=True),
            nullable=True,
        ),
    )

    op.create_index(
        "ix_one_time_prekeys_device_id",
        "one_time_prekeys",
        ["device_id"],
        unique=False,
    )

    op.create_index(
        "ix_one_time_prekeys_consumed",
        "one_time_prekeys",
        ["consumed"],
        unique=False,
    )

    op.create_unique_constraint(
        "uq_one_time_prekey_device_key_id",
        "one_time_prekeys",
        ["device_id", "key_id"],
    )


def downgrade() -> None:
    op.drop_constraint(
        "uq_one_time_prekey_device_key_id",
        "one_time_prekeys",
        type_="unique",
    )

    op.drop_index(
        "ix_one_time_prekeys_consumed",
        table_name="one_time_prekeys",
    )

    op.drop_index(
        "ix_one_time_prekeys_device_id",
        table_name="one_time_prekeys",
    )

    op.drop_table("one_time_prekeys")