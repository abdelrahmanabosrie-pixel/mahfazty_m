# Digital Wallet (Phase 1)

## Run
    docker compose up -d
    cd backend
    python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
    pip install -r requirements.txt
    cp .env.example .env      # set JWT_SECRET: python -c "import secrets;print(secrets.token_hex(32))"
    uvicorn app.main:app --reload --env-file .env

API docs: http://localhost:8000/docs

## Make an admin
    docker compose exec db psql -U postgres -d wallet -c "UPDATE users SET role='admin' WHERE phone='01XXXXXXXXX'"

Amounts are integers in piasters (100 = 1 EGP). Ledger check (must be 0): `SELECT SUM(amount) FROM ledger_entries;`

## App (محفظتي)
    cd app
    flutter create . --platforms=web,android
    flutter pub get
    flutter run -d chrome
Needs Flutter 3.27 or newer. Android emulator: add `--dart-define=API_URL=http://10.0.2.2:8000` (allow cleartext HTTP in the debug manifest).

## Database
schema.sql runs only on an empty volume. To apply changes: `docker compose down -v` (deletes all data), then `docker compose up -d`, and copy the new DATABASE_URL from .env.example into .env.
Checks: `docker compose exec -T db psql -U postgres -d wallet < database/checks.sql`
