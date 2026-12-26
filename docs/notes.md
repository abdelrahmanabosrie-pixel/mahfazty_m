# As built (update the design document to match)
- Ledger is protected by triggers (not REVOKE).
- refresh_tokens: token_hash, user_id, expires_at. Refresh and logout delete the row.
- No seed.sql: the system wallet is inserted by schema.sql; admin is promoted by SQL (README).
- Confirm dialog does not show the remaining daily limit.
- Access tokens live in memory: reloading the app requires login.
- JWT chosen: stateless short access token (15 min) suits mobile and web; refresh tokens stay revocable.
