def one(c, sql, *args): return c.execute(sql, args).fetchone()
def many(c, sql, *args): return c.execute(sql, args).fetchall()

def wallet_of(c, user_id): return one(c, "SELECT * FROM wallets WHERE user_id=%s", user_id)
def system_wallet(c): return one(c, "SELECT * FROM wallets WHERE type='system'")
def lock_wallets(c, ids): return many(c, "SELECT * FROM wallets WHERE id=ANY(%s) ORDER BY id FOR UPDATE", ids)
def balance(c, wallet_id):
    return int(one(c, "SELECT COALESCE(SUM(amount),0) s FROM ledger_entries WHERE wallet_id=%s", wallet_id)["s"])
def sent_today(c, user_id):
    return int(one(c, """SELECT COALESCE(SUM(amount),0) s FROM transactions WHERE initiator_id=%s AND type='transfer'
      AND created_at >= date_trunc('day', now() AT TIME ZONE 'Africa/Cairo') AT TIME ZONE 'Africa/Cairo'""", user_id)["s"])
def insert_tx(c, type_, user_id, amount, key, hash_):
    return one(c, """INSERT INTO transactions(type,initiator_id,amount,idempotency_key,request_hash)
      VALUES(%s,%s,%s,%s,%s) ON CONFLICT(initiator_id,idempotency_key) DO NOTHING RETURNING *""", type_, user_id, amount, key, hash_)
def find_tx(c, user_id, key):
    return one(c, "SELECT * FROM transactions WHERE initiator_id=%s AND idempotency_key=%s", user_id, key)
def add_entry(c, tx_id, wallet_id, amount):
    c.execute("INSERT INTO ledger_entries(transaction_id,wallet_id,amount) VALUES(%s,%s,%s)", (tx_id, wallet_id, amount))
def history(c, wallet_id, offset):
    return many(c, """SELECT t.id,t.type,e.amount,e.created_at FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id
      WHERE e.wallet_id=%s ORDER BY e.created_at DESC LIMIT 20 OFFSET %s""", wallet_id, offset)
