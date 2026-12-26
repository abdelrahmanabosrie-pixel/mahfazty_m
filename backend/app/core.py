import os, time, jwt
from fastapi import Header
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

SECRET = os.environ["JWT_SECRET"]
if len(SECRET) < 32 or SECRET.startswith("change-me"):
    raise RuntimeError("Set a random JWT_SECRET of 32+ characters")
DAILY_LIMIT = int(os.getenv("DAILY_LIMIT_PIASTERS", "1000000"))
pool = ConnectionPool(os.environ["DATABASE_URL"], kwargs={"row_factory": dict_row}, open=False)

class AppError(Exception):
    def __init__(self, status, code, message):
        self.status, self.code, self.message = status, code, message

_hits = {}
def limit(key, max_hits, seconds):  # in memory: one server process only
    now = time.monotonic()
    recent = [t for t in _hits.get(key, []) if now - t < seconds]
    if len(recent) >= max_hits:
        raise AppError(429, "RATE_LIMITED", "Too many attempts, try later")
    _hits[key] = recent + [now]

def current_user(authorization: str = Header("")):
    try:
        return jwt.decode(authorization.removeprefix("Bearer "), SECRET, algorithms=["HS256"], options={"require": ["exp", "sub"]})
    except jwt.PyJWTError:
        raise AppError(401, "UNAUTHORIZED", "Login required")
