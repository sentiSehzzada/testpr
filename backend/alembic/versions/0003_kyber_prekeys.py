"""Add Kyber pre-key material to devices.

Revision ID: 0003_kyber_prekeys
Revises: 0002_prekeys
Create Date: 2026-08-20
"""

from collections.abc import Sequence

from alembic import op
import sqlalchemy as sa


revision: str = "0003_kyber_prekeys"
down_revision: str | Sequence[str] | None = "0002_prekeys"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "devices",
        sa.Column(
            "kyber_prekey_id",
            sa.Integer(),
            nullable=True,
        ),
    )

    op.add_column(
        "devices",
        sa.Column(
            "kyber_prekey_public",
            sa.LargeBinary(),
            nullable=True,
        ),
    )

    op.add_column(
        "devices",
        sa.Column(
            "kyber_prekey_signature",
            sa.LargeBinary(),
            nullable=True,
        ),
    )


def downgrade() -> None:
    op.drop_column("devices", "kyber_prekey_signature")
    op.drop_column("devices", "kyber_prekey_public")
    op.drop_column("devices", "kyber_prekey_id")
