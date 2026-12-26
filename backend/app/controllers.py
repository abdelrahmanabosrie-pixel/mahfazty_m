from uuid import UUID
from typing import Literal
from fastapi import APIRouter, Depends, Header, Query, Request
from pydantic import BaseModel, Field
from . import services, repositories as repo
from .core import pool, current_user, AppError, limit

r = APIRouter()
class Login(BaseModel):
    phone: str = Field(pattern=r"^01\d{9}$")
    password: str = Field(min_length=8, max_length=72)
class Register(Login): full_name: str = Field(min_length=2, max_length=80)
class Token(BaseModel): refresh_token: str
class Amount(BaseModel): amount: int = Field(gt=0, le=10_000_000, strict=True)  # piasters
class Transfer(Amount): recipient_id: UUID
class Message(BaseModel): body: str = Field(min_length=1, max_length=500)
class Status(BaseModel): status: Literal["active", "frozen"]

@r.post("/auth/register", status_code=201)
def register(d: Register): return services.register(d)
@r.post("/auth/login")
def login(d: Login, req: Request):
    limit(("login", req.client.host, d.phone), 5, 900)
    return services.login(d)
@r.post("/auth/refresh")
def refresh(d: Token): return services.refresh(d.refresh_token)
@r.post("/auth/logout", status_code=204)
def logout(d: Token): services.refresh(d.refresh_token, logout=True)

@r.get("/wallet")
def wallet(u=Depends(current_user)):
    with pool.connection() as c:
        w = repo.wallet_of(c, u["sub"])
        return {"id": w["id"], "status": w["status"], "balance": repo.balance(c, w["id"])}
@r.post("/wallet/deposit", status_code=201)
def deposit(d: Amount, u=Depends(current_user), idempotency_key: UUID = Header()):
    return services.move_money(u["sub"], "deposit", d.amount, idempotency_key)
@r.post("/wallet/withdraw", status_code=201)
def withdraw(d: Amount, u=Depends(current_user), idempotency_key: UUID = Header()):
    return services.move_money(u["sub"], "withdraw", d.amount, idempotency_key)
@r.post("/transfers", status_code=201)
def transfer(d: Transfer, u=Depends(current_user), idempotency_key: UUID = Header()):
    return services.move_money(u["sub"], "transfer", d.amount, idempotency_key, d.recipient_id)
@r.get("/transactions")
def transactions(page: int = Query(1, ge=1), u=Depends(current_user)):
    with pool.connection() as c:
        return repo.history(c, repo.wallet_of(c, u["sub"])["id"], (page - 1) * 20)

@r.get("/users/lookup")
def lookup(phone: str, u=Depends(current_user)):
    limit(("lookup", u["sub"]), 20, 60)
    with pool.connection() as c:
        found = repo.one(c, "SELECT id,full_name FROM users WHERE phone=%s", phone)
    if not found: raise AppError(404, "NOT_FOUND", "User not found")
    return found
@r.get("/chats/{other}/messages")
def messages(other: UUID, after_id: int = 0, u=Depends(current_user)):
    with pool.connection() as c:
        return repo.many(c, """SELECT * FROM messages WHERE id>%s AND ((sender_id=%s AND recipient_id=%s)
          OR (sender_id=%s AND recipient_id=%s)) ORDER BY id LIMIT 100""", after_id, u["sub"], other, other, u["sub"])
@r.post("/chats/{other}/messages", status_code=201)
def send(other: UUID, d: Message, u=Depends(current_user)):
    if str(other) == u["sub"]: raise AppError(422, "SELF_CHAT", "Cannot message yourself")
    with pool.connection() as c:
        if not repo.wallet_of(c, other): raise AppError(404, "NOT_FOUND", "User not found")
        return repo.one(c, "INSERT INTO messages(sender_id,recipient_id,body) VALUES(%s,%s,%s) RETURNING *", u["sub"], other, d.body)
@r.patch("/admin/wallets/{wallet_id}")
def set_status(wallet_id: UUID, d: Status, u=Depends(current_user)):
    if u["role"] != "admin": raise AppError(403, "FORBIDDEN", "Admins only")
    with pool.connection() as c:
        w = repo.one(c, "UPDATE wallets SET status=%s WHERE id=%s AND type='user' RETURNING id,status", d.status, wallet_id)
    if not w: raise AppError(404, "NOT_FOUND", "Wallet not found")
    return w
