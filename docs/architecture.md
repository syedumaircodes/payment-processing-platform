# Architecture — how the pieces fit together

## The big picture, in plain terms

A payments platform has several very different jobs: hold people's money, let them log in securely, move money between accounts, and keep a flawless record of everything that happened. Rather than build one giant program that does all of it, this project is built as a collection of small, independent pieces — called **services** — that each specialize in one job and cooperate.

Think of it like a well-run operations team: one member guards the vault (the permanent money records), one handles quick temporary lookups so things feel fast, one is the courier who reliably delivers news between teams, and each application service handles one kind of customer request. If one member is unavailable, the others can keep working.

## The central idea: trust the records, not the code

Money systems live or die by the accuracy of their records. So the design puts the safety rules in the database itself — the permanent record store — instead of relying on application code to always behave. For example, the database refuses to save any transaction where the money going in doesn't equal the money coming out, and it refuses to let anyone edit or delete a money record after it has been written. Even a bug in the application therefore can't corrupt the financial history; a mistake is corrected by adding a new reversing entry, which leaves a clear audit trail.

## Where it is today

This is an early-stage project. The supporting setup and the design of the money records are in place; the payment features themselves are not built yet.

- The **wallet service** — the first application service — is running, but today it only answers a "are you healthy?" check. It has no wallet features.
- The **database, cache, and messaging service** are running locally, but no application code connects to them yet.
- The **money-record design** (accounts, transactions, and debit/credit entries, with the safety rules above) is written in the repository, but it is not yet applied to the running database.
- The **login (auth) and transfer services** are planned but not built.

## How it will work once the pieces are connected

Each service will own its own data — separate databases are already reserved for wallets, logins, and transfers — so one part of the system can't accidentally tamper with another's records. Services will notify each other of important events (for example, "a payment was started" or "a payment completed") through the messaging service rather than calling one another directly. That keeps the whole flow resilient: a temporary failure in one service doesn't break the others, and events can be delivered reliably even if a service is briefly offline.

---

## Appendix: technical details (for engineers)

<details>
<summary>Expand for implementation specifics</summary>

### Current project layout

```
payment-processing-platform/
├── docker-compose.yml      # Local infrastructure (Postgres, Redis, NATS)
├── go.mod                  # Go module definition
├── cmd/
│   └── wallet/
│       └── main.go         # Wallet HTTP service (health endpoint + graceful shutdown)
├── db/wallet/migrations/   # Ledger schema (up/down SQL)
├── deploy/postgres/        # One-time database creation script
└── docs/                   # This documentation
```

### Infrastructure roles

| Component             | Version              | Intended role                                                                                  |
| --------------------- | -------------------- | ---------------------------------------------------------------------------------------------- |
| PostgreSQL 17         | `postgres:17-alpine` | System of record: accounts, transactions, ledger entries                                       |
| Redis 8               | `redis:8-alpine`     | Low-latency caching, rate limiting, idempotency keys, short-lived locks                        |
| NATS 2.11 (JetStream) | `nats:2.11-alpine`   | Async messaging: event-driven workflows (payment initiated/settled/failed), service decoupling |

NATS is started with `-js` (JetStream enabled) and `-m 8222` (monitoring endpoint), indicating durable, at-least-once event delivery is planned rather than fire-and-forget pub/sub.

### Current system diagram

```
                  ┌─────────────────────────────┐
                  │        docker compose       │
                  │                             │
   client ──────► │  wallet service  :8081      │
    (GET          │    └─ GET /healthz          │
     /healthz)    │                             │
                  │  postgres :5432  (pgdata)   │  (defined, unused by code yet)
                  │  redis    :6379            │  (defined, unused by code yet)
                  │  nats     :4222 / 8222     │  (defined, unused by code yet)
                  └─────────────────────────────┘
```

Only the wallet service has application code. The data services are provisioned and healthy but are not yet connected to any code.

### Wallet service design

The wallet service (`cmd/wallet/main.go`) is a single-file Go program demonstrating the baseline pattern expected of future services:

1. **Structured logging** via `log/slog` with a text handler writing to stdout.
2. **HTTP server** using `net/http` with method+path routing (`GET /healthz`) and a 5-second `ReadHeaderTimeout`.
3. **Graceful shutdown** driven by `signal.NotifyContext` listening for `SIGINT`/`SIGTERM`, followed by `srv.Shutdown` with a 10-second deadline.
4. **Fail-fast startup errors** — a non-`ErrServerClosed` listen error is logged and exits with status 1.

</details>
