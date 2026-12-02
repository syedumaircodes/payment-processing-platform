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

COMMIT;
