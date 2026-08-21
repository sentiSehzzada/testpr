#!/usr/bin/env bash
set -euo pipefail
if [ ! -f .env ]; then cp .env.example .env; echo 'Created .env; replace all development secrets before continuing.'; exit 1; fi
docker compose up -d --build
docker compose exec api alembic upgrade head
curl --fail http://localhost:8000/health
