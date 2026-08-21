# Testing checklist

## Backend

- Health endpoint with PostgreSQL and Redis available/unavailable.
- Family account limit of three users.
- Device limit.
- Invalid key material rejection.
- Conversation membership enforcement.
- Message ciphertext-only storage.
- Offline queue delivery.
- Duplicate chunk upload.
- Chunk digest mismatch.
- Missing chunk completion.
- 2 GiB declared size rejection/acceptance boundary.
- Story expiry.
- WebSocket disconnect/reconnect.
- Call signaling authorization.

## Mobile

- Identity generation and persistence.
- Secure storage access.
- Signal first-session establishment.
- Signal subsequent-message encryption/decryption.
- Safety-number verification before trusting a changed identity.
- SQLCipher database lock/unlock.
- Offline message synchronization.
- 5 MiB chunk encryption/upload.
- Interrupted upload resume.
- Image filter/adjustment.
- 10-second video filter.
- WebRTC direct and TURN-relayed calls.
- Screen capture permissions.

## Security release gate

Do not release to family use until dependency scanning, static analysis, mobile permission review, API authorization review, cryptographic review, storage review and an independent penetration/security assessment have passed.
