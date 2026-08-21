# ngrok development

Run the backend locally first:

```bash
docker compose up -d --build
docker compose exec api alembic upgrade head
```

Then expose only the HTTP API:

```bash
ngrok http 8000
```

Use the generated HTTPS URL as the Flutter `API_BASE_URL`:

```bash
flutter run --dart-define=API_BASE_URL=https://YOUR-NGROK-HOST
```

Do not expose PostgreSQL, Redis or MinIO through ngrok.

For WebRTC, configure a reachable TURN server. The laptop's private-network TURN endpoint is not suitable for phones on arbitrary external networks unless the router/firewall and public reachability are configured correctly.
