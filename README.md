# o8m Labs – Full Stack Flutter Assignment

## Overview
Two-sided real-time marketplace:
- Caller pays credits per message/minute.
- Host earns per message/minute (minus platform cut).
- Platform cut applied server-side.
- Calls auto-end when balance reaches zero.

## Tech Stack
- Flutter (iOS + Android)
- Supabase Auth + Postgres
- Supabase Edge Functions (server-authoritative billing + LiveKit tokens)
- Riverpod
- LiveKit (audio/video)
- Firebase Messaging (push notifications only)

## Architecture
Server-authoritative billing with Postgres ledger + Edge Functions.

Tables:
- `users`: user profile + role + wallet
- `host_profiles`: rates, online status, earnings
- `messages`: paid messages
- `call_sessions`: live call session state
- `ledger`: transaction ledger
- `platform_config`: platform cut %

## Phase 1 Features (Implemented)
- [x] Auth + role selection (role immutable after signup)
- [x] Wallet (server-authoritative)
- [x] Host profile setup (rates + online)
- [x] Host discovery
- [x] Paid text messaging (server billing + ledger)
- [x] Audio call billing (server scheduled billing + auto-end)
- [x] Video call billing (server scheduled billing + auto-end)
- [x] Platform cut configurable server-side

## Setup (Supabase)
1. Create Supabase project and copy URL + anon key.
2. Run SQL from `supabase/schema.sql` in Supabase SQL Editor.
3. Deploy Edge Functions from `supabase/functions/` (requires Supabase CLI).
4. Configure Edge Function secrets:
   - `LIVEKIT_URL`, `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET`
   - `FCM_SERVER_KEY` (optional)
5. Schedule billing:
   - Use Supabase cron to call `billing-tick` every minute.

Example CLI:
```
supabase functions deploy livekit-token
supabase functions deploy billing-tick
supabase secrets set LIVEKIT_URL=... LIVEKIT_API_KEY=... LIVEKIT_API_SECRET=...
supabase secrets set FCM_SERVER_KEY=... # optional
```

## Setup (Flutter)
1. Ensure `lib/core/supabase_config.dart` contains URL + anon key.
2. Run `flutter pub get`.
3. Run the app.

## Assumptions
- Payments are mocked via Add Balance buttons.
- Payout is mocked; host earnings tracked only in DB.
- FCM server key is optional; if not set, push is skipped.

## Trade-offs
- Billing is enforced server-side via Edge Functions and SQL.
- LiveKit tokens are issued via Edge Function for security.

## Known Limitations
- No real payment gateway or KYC.
- Low-balance warning is estimate-based (server snapshot + client countdown).

## Demo Video Checklist
- Caller login
- Host login
- Wallet add
- Paid text message
- Audio call billing tick + auto-end
- Video call billing tick + auto-end
- Host earnings updated
# o8m_calling_app




<img width="1440" height="900" alt="Screenshot 2026-02-26 at 3 15 14 PM" src="https://github.com/user-attachments/assets/17c48124-631f-40e5-bb2d-0090d5cc5af4" />

<img width="1440" height="900" alt="Screenshot 2026-02-26 at 3 16 42 PM" src="https://github.com/user-attachments/assets/fd6b6333-0f3b-41d1-9bd1-837d4f82734d" />

<img width="1440" height="900" alt="Screenshot 2026-02-26 at 3 17 45 PM" src="https://github.com/user-attachments/assets/20bc97c6-ac69-4bba-aa0e-f58a590531db" />


