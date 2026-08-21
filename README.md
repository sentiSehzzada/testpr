# Private Family Messenger

A mobile-only, invite-only E2EE messenger for a 2–3 person family network.

## Security target

This project uses a defense-in-depth design. Message plaintext, private identity keys, session state, and media encryption keys are intended to remain on the mobile devices. The backend stores routing metadata and ciphertext. The project is **not independently audited** and therefore must not be marketed as "military grade" or treated as production-secure until an independent security review is completed.

## Stack

- Flutter/Dart mobile client
- FastAPI / Python 3.11+
- PostgreSQL
- Redis
- MinIO/S3-compatible storage
- WebRTC + coturn
- Signal Protocol Dart binding for 1:1 E2EE
- SQLCipher local database

## Development

1. Copy `.env.example` to `.env` and replace secrets.
2. `docker compose up -d --build`
3. `docker compose exec api alembic upgrade head`
4. API: `http://localhost:8000/health`
5. MinIO: `http://localhost:9001`
6. For external phone testing, expose only the API through an HTTPS ngrok tunnel and set the mobile API base URL accordingly.

The Flutter SDK is required to build the mobile client. Run `flutter pub get`, then `flutter run` on an Android/iOS device.

## Production prerequisites

- Replace development secrets.
- Pin all container and package versions.
- Use HTTPS with a real certificate.
- Use a managed or separately secured PostgreSQL/Redis deployment.
- Use S3-compatible object storage with private buckets.
- Deploy coturn with authenticated TURN credentials.
- Configure backups and restore testing.
- Perform dependency, mobile, API, cryptographic and penetration testing.
- Perform an independent cryptographic/security audit before relying on the system for sensitive communications.
