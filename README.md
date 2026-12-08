# Payments Processing Platform

A dependable foundation for handling digital payments — built to hold money in wallets, move it between accounts, and keep a trustworthy record of every transaction.

---

## In plain terms: what is this project?

Think of a payments platform as the engine behind a app like a digital wallet or a money-transfer service. When someone tops up a wallet, pays a merchant, or sends money to a friend, this system is what makes sure:

- the right amount of money moves from the right place to the right place,
- nobody can spend money they don't have,
- and there is a permanent, auditable record of every cent that moved.

This project is that engine. It is being built from the ground up as a set of small, independent pieces (called **services**) that work together — one for wallets, one for logins, one for transfers, and so on.

> **Where things stand:** This is an early-stage project. The foundation — the underlying setup and the design of the money records — is in place. The actual payment features are not built yet, so the system cannot hold or move real money today. See [Where things stand today](#where-things-stand-today) below for an honest, detailed snapshot.

---

## What it is designed to do

The end goal is a platform that can:

| Capability | What that means for a user or client |
| --- | --- |
| **Digital wallets** | Each person has a wallet with a balance, in a specific currency (for example USD). |
| **Money movement** | Money can be added, withdrawn, or transferred between wallets, with the balances updating correctly. |
| **A reliable money record (ledger)** | Every movement is recorded using double-entry accounting — the same method banks use. Each transfer is written down as a matching debit and credit, so the books always balance. |
| **An auditable history** | Records can never be silently edited or deleted. A mistake is corrected by adding a new reversing entry, leaving a clear trail for auditors and support teams. |
| **Fast and reliable operation** | Frequently-needed information is cached for speed, and services communicate through a messaging system so a failure in one part does not break the whole flow. |
| **Safe handling of money changes** | The database itself enforces the rules (for example, rejecting any transaction whose debits and credits don't match), so bad data can't be written even if application code has a bug. |

These are the intended capabilities. The first ones are only partially in place today (see the status section).

---

## Where things stand today

Building this kind of system is like putting in the plumbing and foundations before installing the fixtures. Right now:

**Done:**
- The local development environment is set up and runs reliably on any developer's machine.
- Three separate databases are reserved for future services — one each for **wallets**, **logins (auth)**, and **transfers** — so each part of the system owns its own data.
- The supporting infrastructure is running: a main database, a fast cache, and a messaging service.
- The first application service (the **wallet service**) is running and responds to a basic "are you healthy?" check. It also shuts down cleanly when stopped, so it won't interrupt work in progress.
- The design of the core money-tracking database (the ledger) is written: accounts, transactions, debit/credit entries, automatic balance calculations, and the rules that keep the books balanced and tamper-proof.

**Not done yet (and therefore not usable with real money):**
- The wallet service has no wallet features yet — no balances, top-ups, or transfers. It currently only answers the health check.
- The ledger design exists as a plan in the code repository, but it is not yet applied to the running database or connected to the service.
- There is no user login, no API for moving money, and no automated tests yet.
- The auth and transfer services have not been built.

This is a deliberate, staged approach: prove the foundation is solid before building features on top of it.

---

## The pieces, and the role each one plays

| Piece | Plain-English role |
| --- | --- |
| **Wallet service** | The first piece of the actual application. Think of it as the front door for wallet-related requests. Today it only answers "I'm alive and working." |
| **PostgreSQL database** | The permanent record store — the system of record where account details and money records will live. Data survives restarts. |
| **Redis** | A fast, temporary storage layer used to make frequent lookups quick and to protect the system from abuse (for example, limiting repeated requests). |
| **NATS** | The messaging service that lets the different parts of the system notify each other when something happens (for example, "a payment was started" or "a payment completed"), reliably and without being tightly coupled. |

---

## How to see it running

This is mainly useful for developers, but for anyone curious, starting the system is a two-command process:

1. Start the background infrastructure (database, cache, and messaging):
   ```
   docker compose up -d
   ```
2. Start the wallet service:
   ```
   go run ./cmd/wallet
   ```

Then visiting `http://localhost:8081/healthz` returns `{"status":"ok"}` — the service's way of saying it's alive and healthy. Press `Ctrl+C` to stop it cleanly.

---

## Roadmap — what comes next

The natural next steps, in order:

1. Apply the ledger design to the database and connect the wallet service to it.
2. Add real wallet features: view a balance, top up, and transfer money.
3. Add automated tests so changes can be made safely and confidently.
4. Build the auth (login) and transfer services.
5. Connect services through the messaging system for reliable, event-driven payment flows.

---

## Documentation

More detailed notes are available in the `docs/` folder:

- [Architecture](docs/architecture.md) — how the pieces fit together
- [Infrastructure](docs/infrastructure.md) — the supporting services and how they're configured
- [Wallet service](docs/services/wallet.md) — the first application service
- [Development guide](docs/development.md) — setup and conventions for developers

---

## Appendix: technical details (for engineers)

<details>
<summary>Expand for implementation specifics</summary>

- **Language / runtime:** Go (module `github.com/syedumaircodes/payments-processing-platform`, Go 1.27.3).
- **Local infrastructure** via Docker Compose:
  - PostgreSQL 17 (`postgres:17-alpine`), database/user/password `payments`, persistent volume `pgdata`, `pg_isready` healthcheck.
  - Redis 8 (`redis:8-alpine`) on port `6379`.
  - NATS 2.11 (`nats:2.11-alpine`) with JetStream enabled (`-js`) and monitoring on `:8222`; client port `4222`.
  - On first volume creation, `deploy/postgres/01-create-databases.sql` creates three databases: `wallet`, `auth`, `transfer`.
- **Wallet service** (`cmd/wallet/main.go`): HTTP server on `:8081`, single `GET /healthz` route, `log/slog` text logging to stdout, 5s `ReadHeaderTimeout`, graceful shutdown via `signal.NotifyContext` with a 10s drain window.
- **Ledger schema** (`db/wallet/migrations/000001_init_ledger.up.sql`): `accounts`, `transactions`, and `entries` tables; a `check_transaction_balanced` constraint trigger (deferred to commit) enforcing debits = credits per currency; `transactions_append_only` / `entries_append_only` triggers forbidding updates and deletes; and an `account_balance` view deriving balances from entries. Reversible via the matching `.down.sql`.
- **Project layout:** one binary per service under `cmd/<service>/main.go`; documentation under `docs/`; SQL under `db/` and `deploy/`.
- **Conventions:** conventional commits (e.g. `feat(wallet): ...`).

Useful commands:

```bash
docker compose up -d        # start infrastructure
docker compose ps           # check status
docker compose logs -f      # follow logs
go run ./cmd/wallet         # run wallet service
curl http://localhost:8081/healthz
docker compose down         # stop, keep data
docker compose down -v      # stop and delete Postgres data
```

</details>
