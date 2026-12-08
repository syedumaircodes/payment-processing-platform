# Development guide — getting the project running

## What this guide is, in plain terms

This guide is for anyone who needs to run the project on their own computer or add to it. It explains what you need installed, how to start everything, how to check that it's working, and how to stop it again without leaving a mess behind.

The workflow is short: install the tools, start the supporting services with one command, start the wallet service with another, then check that it answers its health request. When you're finished, one command stops everything, with a second option if you actually want to throw away the stored test data.

Each step below is followed by the exact command, so you can follow along even if the reasoning behind a step is new to you.

---

## Before you start (prerequisites)

| What you need | Why it's needed |
| --- | --- |
| **Go 1.27.3 or newer** | The programming language and tools used to build and run the services. |
| **Docker + Docker Compose** | Runs the supporting services (database, cache, messaging) in self-contained containers so you don't have to install and configure them yourself. |
| **Git** | To obtain a copy of the project and track changes to it. |

## Get it running

```bash
# 1. Clone and enter the repository
git clone <repo-url>
cd payment-processing-platform

# 2. Start infrastructure (optional for the wallet service — it has no dependencies yet)
docker compose up -d

# 3. Run the wallet service
go run ./cmd/wallet

# 4. Verify — you should see {"status":"ok"}
curl http://localhost:8081/healthz
```

**What just happened:** step 2 started the database, cache, and messaging service in the background. Step 3 started the wallet service, which listens on port `8081`. Step 4 asked it "are you healthy?" and it replied that it is. Note that starting the supporting services is optional right now, because the wallet service doesn't use them yet.

## Day-to-day commands

```bash
# Build a single service, or everything
go build -o wallet.exe ./cmd/wallet
go build ./...

# Run tests (there are no test files yet, so this currently finds nothing to run)
go test ./...

# Check formatting and common issues
gofmt -l .
go vet ./...
```

## Stopping cleanly

Press `Ctrl+C` where the wallet service is running — it stops gracefully, giving any work in progress up to 10 seconds to finish. To stop the supporting services:

```bash
docker compose down      # stop, but keep the database data for next time
docker compose down -v   # stop AND delete the persisted database data
```

Use the second command only when you want to start from a completely clean slate — it permanently deletes the stored data.

## Project layout

```
payment-processing-platform/
├── cmd/
│   └── wallet/          # Entry points for services (one per service)
│       └── main.go
├── db/                  # Database schema and migration files
├── deploy/              # One-time setup scripts run by Docker
├── docker-compose.yml   # Local infrastructure
├── go.mod               # Module: github.com/syedumaircodes/payments-processing-platform
└── docs/                # Documentation
```

Conventions so far:

- One binary per service under `cmd/<service>/main.go`
- Conventional commits, e.g. `feat(wallet): ...`, `chore: ...`

## Adding a new service

1. Create `cmd/<name>/main.go`.
2. Follow the wallet service pattern: `slog` logger, `http.ServeMux` with method-aware routes, `signal.NotifyContext` + `srv.Shutdown` with a 10s timeout, and `ReadHeaderTimeout`.
3. Choose a port not already in use (the wallet service uses `8081`).
4. Document it under `docs/services/`.
