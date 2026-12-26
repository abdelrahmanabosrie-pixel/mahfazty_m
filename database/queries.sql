-- Queries used by the API ($n = parameter)
-- auth
INSERT INTO users(full_name,phone,password_hash) VALUES($1,$2,$3) RETURNING id,full_name,phone;
INSERT INTO wallets(user_id) VALUES($1);
SELECT * FROM users WHERE phone=$1;
INSERT INTO refresh_tokens VALUES($1,$2,now()+interval '7 days');
DELETE FROM refresh_tokens r USING users u WHERE r.token_hash=$1 AND u.id=r.user_id AND r.expires_at>now() RETURNING u.id,u.role;
-- wallet
SELECT * FROM wallets WHERE user_id=$1;
SELECT * FROM wallets WHERE type='system';
SELECT COALESCE(SUM(amount),0) FROM ledger_entries WHERE wallet_id=$1;
-- money (one DB transaction)
INSERT INTO transactions(type,initiator_id,amount,idempotency_key,request_hash) VALUES($1,$2,$3,$4,$5)
 ON CONFLICT(initiator_id,idempotency_key) DO NOTHING RETURNING *;
SELECT * FROM transactions WHERE initiator_id=$1 AND idempotency_key=$2;
SELECT * FROM wallets WHERE id=ANY($1) ORDER BY id FOR UPDATE;
SELECT COALESCE(SUM(amount),0) FROM transactions WHERE initiator_id=$1 AND type='transfer'
 AND created_at >= date_trunc('day', now() AT TIME ZONE 'Africa/Cairo') AT TIME ZONE 'Africa/Cairo';
INSERT INTO ledger_entries(transaction_id,wallet_id,amount) VALUES($1,$2,$3);
-- history
SELECT t.id,t.type,e.amount,e.created_at FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id
 WHERE e.wallet_id=$1 ORDER BY e.created_at DESC LIMIT 20 OFFSET $2;
-- lookup, chat, admin
SELECT id,full_name FROM users WHERE phone=$1;
SELECT * FROM messages WHERE id>$1 AND ((sender_id=$2 AND recipient_id=$3) OR (sender_id=$3 AND recipient_id=$2)) ORDER BY id LIMIT 100;
INSERT INTO messages(sender_id,recipient_id,body) VALUES($1,$2,$3) RETURNING *;
UPDATE wallets SET status=$1 WHERE id=$2 AND type='user' RETURNING id,status;
