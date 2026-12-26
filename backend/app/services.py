import hashlib, secrets, time, jwt, psycopg
from argon2 import PasswordHasher
from argon2.exceptions import VerificationError
from . import repositories as repo
from .core import pool, AppError, SECRET, DAILY_LIMIT

ph = PasswordHasher()
DUMMY = ph.hash("no-such-user")
digest = lambda s: hashlib.sha256(s.encode()).hexdigest()

def register(d):
    try:
        with pool.connection() as c:
            u = repo.one(c, "INSERT INTO users(full_name,phone,password_hash) VALUES(%s,%s,%s) RETURNING id,full_name,phone",
                         d.full_name, d.phone, ph.hash(d.password))
            c.execute("INSERT INTO wallets(user_id) VALUES(%s)", (u["id"],))
            return u
    except psycopg.errors.UniqueViolation:
        raise AppError(409, "PHONE_TAKEN", "Phone already registered")

def _tokens(c, u):
    refresh = secrets.token_urlsafe(32)
    c.execute("INSERT INTO refresh_tokens VALUES(%s,%s,now()+interval '7 days')", (digest(refresh), u["id"]))
    access = jwt.encode({"sub": str(u["id"]), "role": u["role"], "exp": int(time.time()) + 900}, SECRET, "HS256")
    return {"access_token": access, "refresh_token": refresh}

def login(d):
    with pool.connection() as c:
        u = repo.one(c, "SELECT * FROM users WHERE phone=%s", d.phone)
        try:
            ph.verify(u["password_hash"] if u else DUMMY, d.password)  # same time either way
            if not u: raise VerificationError
        except VerificationError:
            raise AppError(401, "BAD_CREDENTIALS", "Wrong phone or password")
        return _tokens(c, u)

def refresh(token, logout=False):
    with pool.connection() as c:
        u = repo.one(c, """DELETE FROM refresh_tokens r USING users u WHERE r.token_hash=%s AND u.id=r.user_id
          AND r.expires_at>now() RETURNING u.id,u.role""", digest(token))
        if not u: raise AppError(401, "UNAUTHORIZED", "Invalid refresh token")
        return None if logout else _tokens(c, u)

def move_money(user_id, type_, amount, key, to=None):
    # one DB transaction: any exception rolls everything back
    with pool.connection() as c:
        me = repo.wallet_of(c, user_id)
        h = digest(f"{type_}:{amount}:{to}")
        tx = repo.insert_tx(c, type_, user_id, amount, key, h)
        if not tx:
            old = repo.find_tx(c, user_id, key)
            if old["request_hash"] != h: raise AppError(409, "KEY_REUSED", "Key used for another request")
            return old
        other = repo.wallet_of(c, to) if type_ == "transfer" else repo.system_wallet(c)
        if not other: raise AppError(404, "NOT_FOUND", "Recipient not found")
        if other["id"] == me["id"]: raise AppError(422, "SELF_TRANSFER", "Cannot transfer to yourself")
        ids = [me["id"]] + ([other["id"]] if type_ == "transfer" else [])
        if any(w["status"] != "active" for w in repo.lock_wallets(c, ids)):
            raise AppError(403, "WALLET_FROZEN", "Wallet is frozen")
        if type_ != "deposit" and repo.balance(c, me["id"]) < amount:
            raise AppError(422, "INSUFFICIENT_FUNDS", "Not enough balance")
        if type_ == "transfer" and repo.sent_today(c, user_id) > DAILY_LIMIT:
            raise AppError(422, "DAILY_LIMIT", "Daily transfer limit exceeded")
        sign = 1 if type_ == "deposit" else -1
        repo.add_entry(c, tx["id"], me["id"], sign * amount)
        repo.add_entry(c, tx["id"], other["id"], -sign * amount)
        return tx
