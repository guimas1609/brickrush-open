# Ranked staging setup

The game includes ranked entry points from both the weekly ranking screen and the online lobby. Public results and ranked rooms remain fail-closed until the staging service has its storage and official race authority configured.

## Game project settings

`project.godot` points sign-in and ranking requests at the test Worker. These are the exact settings:

```ini
config/online_auth_endpoint="https://brick-rush-online-test.vamo-lutar.workers.dev"
config/ranking_api_url="https://brick-rush-online-test.vamo-lutar.workers.dev"
config/ranking_public_enabled=false
```

Sign-in is accepted only when the editable server address matches `application/config/online_auth_endpoint`; account tokens are stored with that origin and sent only in ranked joins to the same configured origin. Private legacy room joins omit the account token. The ranked entry action is available in the online lobby. The ranking screen also shows it when `ranking_public_enabled=true` and `ranking_api_url` is nonempty.

After D1 is provisioned and both migrations are applied, set `config/ranking_public_enabled=true` to display public results and expose ranked entry on the ranking screen.

To use a different staging Worker, update both `config/online_auth_endpoint` and `config/ranking_api_url`; set `config/ranking_public_enabled` only after its result store is available. Register that Worker's `/auth/google/callback` URL with the Google OAuth client. Do not put OAuth secrets in `project.godot` or the game build.

## Worker settings still required

The online Worker currently has no D1 binding because its database ID has not been provisioned in this repository. Add this to `tools/online/wrangler.toml` after creating the staging D1 database:

```toml
[[d1_databases]]
binding = "RANKINGS"
database_name = "brick-rush-rankings"
database_id = "<staging D1 database ID>"
migrations_dir = "../web/cloudflare/migrations"
```

Apply migrations `0001_weekly_results.sql` and `0002_atomic_ranked_finishers.sql` to that database before enabling public reads. The current `ENABLE_RANKED = "false"` setting must remain false until an official authority runner is online and its `OFFICIAL_SERVICE_TOKEN` and shared `JWT_SECRET` are configured as Worker secrets. After that, enable ranked rooms in the staging Worker. Never put either secret in the game client.
