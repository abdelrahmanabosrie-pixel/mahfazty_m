CREATE TABLE users(id UUID PRIMARY KEY DEFAULT gen_random_uuid(), full_name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE,
 password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'user' CHECK(role IN('user','admin')), created_at TIMESTAMPTZ NOT NULL DEFAULT now());
CREATE TABLE wallets(id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID UNIQUE REFERENCES users(id),
 type TEXT NOT NULL DEFAULT 'user' CHECK(type IN('user','system')), status TEXT NOT NULL DEFAULT 'active' CHECK(status IN('active','frozen')),
 CHECK((type='system')=(user_id IS NULL)));
CREATE TABLE transactions(id UUID PRIMARY KEY DEFAULT gen_random_uuid(), type TEXT NOT NULL CHECK(type IN('deposit','withdraw','transfer')),
 initiator_id UUID NOT NULL REFERENCES users(id), amount BIGINT NOT NULL CHECK(amount>0), idempotency_key UUID NOT NULL,
 request_hash TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), UNIQUE(initiator_id,idempotency_key));
CREATE TABLE ledger_entries(id BIGSERIAL PRIMARY KEY, transaction_id UUID NOT NULL REFERENCES transactions(id),
 wallet_id UUID NOT NULL REFERENCES wallets(id), amount BIGINT NOT NULL CHECK(amount<>0),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), UNIQUE(transaction_id,wallet_id));
CREATE TABLE messages(id BIGSERIAL PRIMARY KEY, sender_id UUID NOT NULL REFERENCES users(id), recipient_id UUID NOT NULL REFERENCES users(id),
 body TEXT NOT NULL CHECK(char_length(body) BETWEEN 1 AND 500), created_at TIMESTAMPTZ NOT NULL DEFAULT now(), CHECK(sender_id<>recipient_id));
CREATE TABLE refresh_tokens(token_hash TEXT PRIMARY KEY, user_id UUID NOT NULL REFERENCES users(id), expires_at TIMESTAMPTZ NOT NULL);
CREATE INDEX idx_ledger_wallet ON ledger_entries(wallet_id,created_at DESC);
CREATE INDEX idx_tx_daily ON transactions(initiator_id,created_at);
CREATE INDEX idx_chat ON messages(sender_id,recipient_id,id);
CREATE FUNCTION append_only() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'ledger is append-only'; END $$;
CREATE TRIGGER t1 BEFORE UPDATE OR DELETE ON ledger_entries FOR EACH ROW EXECUTE FUNCTION append_only();
CREATE TRIGGER t2 BEFORE UPDATE OR DELETE ON transactions FOR EACH ROW EXECUTE FUNCTION append_only();
INSERT INTO wallets(type) VALUES('system');

-- every transaction's entries must sum to zero (checked at COMMIT)
CREATE FUNCTION check_balanced() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF (SELECT SUM(amount) FROM ledger_entries WHERE transaction_id=NEW.transaction_id) <> 0 THEN
   RAISE EXCEPTION 'unbalanced transaction %', NEW.transaction_id;
 END IF;
 RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER balanced AFTER INSERT ON ledger_entries
 DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_balanced();

-- least-privilege user for the API (development password: change it outside your machine)
CREATE ROLE app_user LOGIN PASSWORD 'app_dev';
GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT ON users, wallets, transactions, ledger_entries, messages, refresh_tokens TO app_user;
GRANT UPDATE (status) ON wallets TO app_user;
GRANT DELETE ON refresh_tokens TO app_user;
GRANT USAGE ON SEQUENCE ledger_entries_id_seq, messages_id_seq TO app_user;
