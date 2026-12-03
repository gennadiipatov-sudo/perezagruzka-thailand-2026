# ПЕРЕЗАГРУЗКА | THAILAND 2026
## Architecture v1

### Product boundaries

- Telegram Bot: onboarding, invitations, commands, scheduled messages, and media intake.
- Telegram Mini App: game UI. Hosted initially on GitHub Pages; the backend remains independent of the hosting provider.
- Cloudflare Worker: HTTPS API, Telegram webhook, scheduled jobs, authentication, sync, and media authorization.
- Cloudflare D1: relational source of truth for players, game sessions, event ledger, deferred cards, and archive metadata.
- Cloudflare R2: photo/video object storage. D1 stores metadata and object keys, never binary media.
- Browser local storage / IndexedDB: offline queue and cached game content. IndexedDB is the preferred durable queue for the production app.

### Request and trust model

1. Mini App sends Telegram.WebApp.initData to the Worker over HTTPS.
2. Worker validates Telegram's signature and auth_date before trusting the Telegram user ID.
3. Worker maps that Telegram user to a player membership. Display names from the client are not identity proof.
4. All score and turn changes are appended as events with a client-generated UUID.
5. The event UUID is unique in D1. Replaying an event during sync is therefore idempotent.
6. The server applies accepted events in a transaction and returns the authoritative state and acknowledged event IDs.
7. Bot token and webhook secret exist only as Worker secrets. Never place them in GitHub, frontend JavaScript, screenshots, or chat.

### Game modes

- Shared online mode: each participant uses their own Telegram account/device. Server state is authoritative.
- Local party mode: three player slots on one device. Events are queued locally and synced when online.
- Offline mode cannot provide live synchronization between separate phones. Each device works from its last downloaded state until connectivity returns.

### Core event types

- `answer.accepted`: player answered; award configured TC.
- `answer.declined`: player declined; apply configured penalty.
- `question.deferred`: store question and selected playful reminder label; no immediate score change.
- `deferred.resolved`: later answer or decline; apply reward or penalty.
- `mission.completed`: mission completion and optional evidence metadata.
- `media.attached`: archive media linked to player, session, mission/card, and timestamp.
- `mode.changed`: travel / Phuket mode change.

Each event includes: `event_id`, `session_id`, `player_id`, `type`, `payload`, `client_created_at`, and `client_id`.

### Initial data model

See `db/schema.sql`. IDs are opaque text UUIDs. Telegram user IDs are stored as text to avoid integer precision issues in JavaScript clients.

### API contract (planned)

- `GET /health` — public health check.
- `POST /api/auth/telegram` — validate initData and return a short-lived app session.
- `GET /api/me` — current player and memberships.
- `POST /api/groups/join` — claim a one-time invite code.
- `GET /api/sessions/:id/state` — authoritative game state.
- `POST /api/sessions/:id/events` — submit an idempotent batch of events.
- `POST /api/media/upload-url` — authorize a bounded media upload.
- `POST /api/media/complete` — save media metadata after upload.
- `POST /telegram/webhook` — Telegram Bot API updates.
- `scheduled()` — scheduled bot notifications, once time and copy are approved.

### Offline sync invariants

- Never overwrite server state with a stale client snapshot.
- Upload events, not a replacement copy of the entire score/state.
- Every client event has a stable UUID and is safe to retry.
- Server returns accepted, duplicate, or rejected event IDs with reasons.
- Conflicting turn actions are resolved by server ordering and session version; the client must show the authoritative state after sync.
- Keep a local copy until the server acknowledges each event.
- Media uploads are retried separately from game events; an event can exist before its evidence upload finishes.

### Privacy and security

- Do not collect more profile data than the game needs.
- Keep invite codes one-time and expiring.
- Validate all payloads and enforce membership/role checks on every session route.
- Rate-limit webhook and public endpoints.
- Verify Telegram webhook secret header.
- Use short-lived signed upload URLs and enforce file type/size limits.
- Do not expose R2 bucket credentials or bot token to the client.

### Deployment sequence

1. Keep GitHub Pages as the current frontend host.
2. Create Cloudflare Worker and D1 database; add R2 when media archive is implemented.
3. Store bot token and webhook secret as Worker secrets.
4. Deploy Worker and configure Telegram webhook.
5. Add Telegram initData validation and player linking.
6. Add event sync and verify retries/duplicates.
7. Add R2 media uploads and scheduled messages.
8. Add PWA caching and test airplane-mode behavior on iPhone and Android.

### Decisions still requiring owner approval

- Decline penalty: current prototype shows -20 TC; confirm before treating it as final.
- Answer reward: current prototype shows +10 TC; confirm before treating it as final.
- Daily reminder time: 08:30 Kazakhstan time was suggested, not confirmed.
- Group invite policy and whether Masha/Liza should receive their own bot onboarding links.
- Media retention and maximum video size.
