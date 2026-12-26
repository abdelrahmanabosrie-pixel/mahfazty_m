# Security review
Covered: argon2 password hashes, parameterised SQL, identity from the token, 15-minute access tokens, rotating refresh tokens, login and lookup rate limits, append-only ledger.
Not covered (before any real use): HTTPS; a secret database password (app_user has a development one); shared rate-limit storage and limits on register; access tokens stay valid up to 15 minutes after logout; no refresh-token reuse detection; no OTP or transfer PIN.
