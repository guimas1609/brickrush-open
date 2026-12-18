# Google identity for online play

The optional account button uses Google OAuth authorization code flow. The game opens the system browser, then polls a short lived session. OAuth codes and account tokens are never placed in the callback URL.

Configure these Worker secrets/variables before enabling sign-in:

- `GOOGLE_CLIENT_ID` — OAuth web application client ID.
- `GOOGLE_CLIENT_SECRET` — OAuth client secret; store as a Worker secret.
- `GOOGLE_REDIRECT_URI` — exact public callback URL, ending in `/auth/google/callback`. Register the same URL in Google Cloud Console.
- `JWT_SECRET` — a random secret shared only by the Worker and the official race service. Use at least 32 random bytes and store as a Worker secret.

The Worker also needs the `AUTH_SESSIONS` Durable Object binding exported by `google_auth.mjs`. The client accepts only an account JWT issued by the Worker. The JWT carries a stable Google `sub` identity, expires after 30 days, and is returned once through a 10 minute polling session. No Google client secret or service secret belongs in the game build.

Until the OAuth client, callback URL, Durable Object migration, and secrets are configured in the deployed Worker, the game should show sign-in as unavailable and keep private legacy rooms usable.
