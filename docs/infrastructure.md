# Infrastructure — the behind-the-scenes services

## What this is, in plain terms

A payments platform needs a few reliable services running underneath it, much like a building needs plumbing, electricity, and a phone line before the offices can open. This project defines those supporting services in a single file so that any developer can start the whole environment on their own computer with one command:

- a **permanent record store (database)** — the vault where account details and money records will live, kept safe across restarts;
- a **fast temporary store (cache)** — useful for quick lookups and for protecting the system from misuse, such as repeated requests;
- a **messaging service** — the courier that carries notifications between the different parts of the platform, reliably and without losing them.

Each application service will eventually get its own dedicated database (one for wallets, one for logins, one for transfers), so that each part of the system owns and controls its own data.

> **Worth knowing:** these supporting services are up and healthy, but no application code uses them yet. The wallet service currently runs on its own. They are ready and waiting for the features that will connect to them.

---

## Appendix: technical details (for engineers)

<details>
<summary>Expand for implementation specifics</summary>

All local infrastructure is defined in [`docker-compose.yml`](../docker-compose.yml) and runs three services plus one named volume.

### Services

#### PostgreSQL 17 (`payments-postgres`)

- **Image:** `postgres:17-alpine`
- **Port:** `5432:5432`
- **Database / user / password:** `payments` / `payments` / `payments` (development credentials — do not reuse outside local dev)
- **Volume:** named volume `pgdata` mounted at `/var/lib/postgresql/data`, so data survives container restarts
- **Healthcheck:** `pg_isready -U payments` every 5s, 3s timeout, 10 retries

#### Redis 8 (`payments-redis`)

- **Image:** `redis:8-alpine`
- **Port:** `6379:6379`
- No volume or healthcheck configured (ephemeral local cache is acceptable for development).

#### NATS 2.11 (`payments-nats`)

- **Image:** `nats:2.11-alpine`
- **Command:** `-js -m 8222`
  - `-js` enables **JetStream** (durable streams, at-least-once delivery)
  - `-m 8222` exposes the HTTP **monitoring** endpoint
- **Ports:**
  - `4222:4222` — client connections
  - `8222:8222` — monitoring (`/healthz`, `/varz`, etc.)

### Volumes

| Volume | Purpose |
| --- | --- |
| `pgdata` | Persists PostgreSQL data across container recreation |

### One-time database creation

On first creation of the Postgres volume, [`../deploy/postgres/01-create-databases.sql`](../deploy/postgres/01-create-databases.sql) creates three separate databases: `wallet`, `auth`, and `transfer`. It runs only once, when the volume is first created.

### Usage

```bash
# Start all services in the background
docker compose up -d

# Check status and health
docker compose ps

# Follow logs
docker compose logs -f

# Stop (data in pgdata is retained)
docker compose down

# Stop and DELETE persisted Postgres data
docker compose down -v
```

### Current integration status

| Service | Used by application code? |
| --- | --- |
| PostgreSQL | No — no driver or connection code yet |
| Redis | No |
| NATS | No |

The wallet service currently runs standalone and does not depend on any of these containers.

</details>
