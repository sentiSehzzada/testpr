# Security model

## Protected data

The server is designed to store ciphertext rather than message plaintext. Device private identity keys are generated and stored by the mobile application. Media is encrypted on-device before upload.

## Trust boundaries

1. Mobile device: trusted endpoint; private keys remain here.
2. API server: untrusted relay/storage service.
3. PostgreSQL: untrusted metadata/ciphertext store.
4. Redis: ephemeral untrusted presence and pub/sub state.
5. MinIO/S3: untrusted ciphertext object store.
6. TURN: encrypted WebRTC relay but still metadata-visible to infrastructure.

## Threats addressed by design

- Server database disclosure of message content.
- Passive network interception through TLS plus E2EE.
- Message replay through message identifiers and Signal protocol semantics.
- Device revocation through server-side device status.
- Media integrity through per-chunk SHA-256 and whole-object hashing.

## Threats that still require engineering/audit

- Compromised mobile endpoint.
- Malicious OS/rooted device.
- Metadata leakage.
- Account takeover.
- Supply-chain compromise.
- Incorrect cryptographic store persistence.
- WebRTC signaling authorization.
- Abuse and denial-of-service.
- Backup security.
- Native plugin vulnerabilities.

The included Flutter Signal store currently uses the package's in-memory protocol store for active sessions while identity material is protected in platform secure storage. A production release must replace this with a durable transactional Signal store before it is trusted for long-lived messaging. This is an explicit security limitation, not a placeholder.
