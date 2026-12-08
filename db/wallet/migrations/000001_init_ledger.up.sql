BEGIN;

-- Custom enum describing whether a ledger entry moves money in or out.
CREATE TYPE entry_direction AS ENUM ('debit', 'credit');

-- An account belongs either to a user (digital wallet, bank account, ...) or
-- to the bank itself, which is where deposits originate.
CREATE TABLE accounts (
    id              uuid             PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id        uuid,
    name            text             NOT NULL CHECK (name <> ''),
    currency        text             NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    normal_balance  entry_direction  NOT NULL,
    created_at      timestamptz      NOT NULL DEFAULT now(),
    UNIQUE (id, currency)
);

CREATE INDEX accounts_owner_idx ON accounts (owner_id);

-- The journal: one row per movement of money.
CREATE TABLE transactions (
    id           uuid         PRIMARY KEY DEFAULT gen_random_uuid(),
    description  text         NOT NULL,
    created_at   timestamptz  NOT NULL DEFAULT now()
);

-- Entries hold the individual debit/credit lines of a transaction.
CREATE TABLE entries (
    id              bigint           GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transaction_id  uuid             NOT NULL REFERENCES transactions (id),
    account_id      uuid             NOT NULL,
    direction       entry_direction  NOT NULL,
    amount          bigint           NOT NULL CHECK (amount > 0),
    currency        text             NOT NULL,
    created_at      timestamptz      NOT NULL DEFAULT now(),
    FOREIGN KEY (account_id, currency) REFERENCES accounts (id, currency)
);

CREATE INDEX entries_transaction_id_idx ON entries (transaction_id);
CREATE INDEX entries_account_id_idx ON entries (account_id);

-- A transaction must have entries, and debits must equal credits in every
-- currency. This is checked at COMMIT, once all the entries exist.
CREATE FUNCTION check_transaction_balanced() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    tx_id uuid;
BEGIN
    IF TG_TABLE_NAME = 'transactions' THEN
        tx_id := NEW.id;
    ELSE
        tx_id := NEW.transaction_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM entries
        WHERE transaction_id = tx_id
    ) THEN
        RAISE EXCEPTION 'transaction % has no entries', tx_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM entries
        WHERE transaction_id = tx_id
        GROUP BY currency
        HAVING SUM(CASE direction WHEN 'debit' THEN amount ELSE -amount END) <> 0
    ) THEN
        RAISE EXCEPTION 'transaction % is not balanced', tx_id
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER transactions_balanced
    AFTER INSERT ON transactions
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION check_transaction_balanced();


CREATE CONSTRAINT TRIGGER entries_balanced
    AFTER INSERT ON entries
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION check_transaction_balanced();


COMMIT;
