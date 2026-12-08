BEGIN;

DROP VIEW IF EXISTS account_balance;

DROP TRIGGER IF EXISTS entries_append_only ON entries;
DROP TRIGGER IF EXISTS transactions_append_only ON transactions;

DROP TRIGGER IF EXISTS entries_balanced ON entries;
DROP TRIGGER IF EXISTS transactions_balanced ON transactions;

DROP FUNCTION IF EXISTS forbid_ledger_changes();
DROP FUNCTION IF EXISTS check_transaction_balanced();

DROP INDEX IF EXISTS entries_account_id_idx;
DROP INDEX IF EXISTS entries_transaction_id_idx;
DROP TABLE IF EXISTS entries;

DROP TABLE IF EXISTS transactions;

DROP INDEX IF EXISTS accounts_owner_idx;
DROP TABLE IF EXISTS accounts;

DROP TYPE IF EXISTS entry_direction;

COMMIT;
