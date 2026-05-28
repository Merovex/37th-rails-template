# Deployment

The default stack: **Kamal** to a single Linux box (or a small fleet), with
Solid Queue/Cache/Cable in separate SQLite files mounted on persistent volumes.
This matches the Rails 8 / Once.com positioning: own your servers, no managed
DB, no Redis.

If your scale outgrows this, swap SQLite for PostgreSQL/MySQL without changing
the app shape. Solid Queue/Cache/Cable run on any of them.

---

## First-time setup

### 1. Provision a server

Anything that runs Docker. Hetzner, DigitalOcean, your own hardware. 4 GB RAM
is plenty for low-traffic. SSD strongly preferred (SQLite is write-bound).

### 2. Configure Kamal

The `kamal` gem and `config/deploy.yml` ship with Rails 8. Set:

```yaml
service: post-reference-app
image: yourname/post-reference-app

servers:
  web:
    - your.server.ip

  jobs:
    hosts:
      - your.server.ip
    cmd: bin/jobs

registry:
  username: yourname
  password:
    - KAMAL_REGISTRY_PASSWORD

env:
  clear:
    DB_HOST: 127.0.0.1
  secret:
    - RAILS_MASTER_KEY

volumes:
  - "/var/post-reference-app/storage:/rails/storage"

asset_path: /rails/public/assets
```

### 3. Initial deploy

```bash
bin/kamal setup       # one-time: install Docker on the server, push image
bin/kamal deploy      # subsequent deploys
```

### 4. Run migrations on the server

Migrations don't run automatically. After deploy:

```bash
bin/kamal app exec --interactive --reuse "bin/rails db:prepare"
```

This handles all four DBs (primary, queue, cache, cable).

---

## What runs in production

Two processes:

| Process | Purpose | Started by Kamal as |
|---|---|---|
| `bin/rails server` (via Thruster + Puma) | HTTP | `web` role |
| `bin/jobs` | Solid Queue worker | `jobs` role |

Thruster handles HTTP/2, compression, asset caching, X-Sendfile in front of
Puma. It's a thin Go proxy and ships in the Rails 8 Gemfile.

---

## Secrets

`config/credentials/production.yml.enc` is encrypted with `RAILS_MASTER_KEY`.
Decrypt with `bin/rails credentials:edit --environment production`.

Set on the server via Kamal `env.secret` block. The master key never goes
into the repo (`.gitignore` already excludes `config/master.key`).

Things that belong in credentials:
- SMTP password
- Webhook signing global secret (if you use one)
- Third-party API keys

Things that don't:
- Database connection strings (they're local SQLite files)
- Asset host URLs (use `config/environments/production.rb`)

---

## SMTP

The mailer uses `Rails.configuration.action_mailer.smtp_settings`. Set in
`config/environments/production.rb`:

```ruby
config.action_mailer.delivery_method = :smtp
config.action_mailer.smtp_settings = {
  address:        "smtp.postmarkapp.com",
  port:           587,
  authentication: :plain,
  user_name:      Rails.application.credentials.dig(:smtp, :user),
  password:       Rails.application.credentials.dig(:smtp, :password),
}
config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST") }
```

Magic links are the only mail this app sends. If SMTP is down, sign-in
breaks — consider a fallback channel for ops (SSH-able rescue route).

---

## Backups

SQLite makes this trivial. Three files matter (per environment):

- `storage/production.sqlite3` — domain data
- `storage/production_queue.sqlite3` — in-flight jobs
- `storage/production_cable.sqlite3` — recent broadcasts
- `storage/production_cache.sqlite3` — disposable; don't bother backing up

Use [Litestream](https://litestream.io) for continuous replication to S3 / R2 /
B2. Add the Litestream binary to the Dockerfile, configure it to replicate
the primary and queue DBs.

```yaml
# litestream.yml
dbs:
  - path: /rails/storage/production.sqlite3
    replicas:
      - url: s3://your-bucket/production.sqlite3
  - path: /rails/storage/production_queue.sqlite3
    replicas:
      - url: s3://your-bucket/production_queue.sqlite3
```

---

## Production checklist

Before going live:

- [ ] `RAILS_MASTER_KEY` set on the server
- [ ] SMTP credentials in `config/credentials/production.yml.enc`
- [ ] `config.force_ssl = true` in `config/environments/production.rb`
- [ ] `config.action_mailer.default_url_options[:host]` set
- [ ] Litestream (or equivalent) backing up `production.sqlite3`
- [ ] Server DNS pointed at the box; TLS certificate provisioned (Let's Encrypt via Kamal proxy)
- [ ] `bin/rails db:prepare` ran on first deploy
- [ ] Webhook signing secret rotated from any dev defaults
- [ ] Rate limits actually enforce (test by hitting `POST /session` 11+ times)
- [ ] Brakeman clean: `bundle exec brakeman -A --no-pager`
- [ ] No bundler-audit issues: `bundle exec bundler-audit check --update`
- [ ] Tests pass: `bin/rails test`

---

## Observability

Minimal viable monitoring:

- **Logs:** stdout → journalctl. Add `config.log_tags = [:request_id, :account_id]`
  for trace-ability. The `Current.account` is already available; tag it.
- **Uptime:** something hits `/up` every 30s. UptimeRobot, Better Stack, or your
  own cron + curl + Pushover.
- **Job queue depth:** add a `bin/rails runner` cron that alerts if
  `SolidQueue::Job.where(finished_at: nil).count > N`.

If you outgrow that:

- **Yabeda + Prometheus** for metrics
- **OpenTelemetry** for distributed tracing
- **console1984 + audits1984** for production console auditing
- **Sentry / Honeybadger** for exception reporting

These are gems, not vanilla Rails — add only when the log+up monitoring is no
longer enough.

---

## Zero-downtime deploys

Kamal handles rolling deploys by default. The only caveat: long-running
migrations can block. If you need to add an index on a large table, use
`disable_ddl_transaction!` and `algorithm: :concurrently` (PostgreSQL) or
schedule the migration during a low-traffic window.

SQLite doesn't have concurrent index creation. For tables with > ~1M rows you
may need brief downtime, or a custom dance with offline rebuilding.

---

## Scaling out

When SQLite stops being enough:

1. **Vertical first.** Bigger box, faster SSD. SQLite on NVMe is shockingly
   fast.
2. **Read replicas.** Litestream can replicate to read-only copies that
   `ActiveRecord::Base.connected_to(role: :reading)` queries.
3. **Switch to PostgreSQL.** Single change to `config/database.yml`, replace
   `gem "sqlite3"` with `gem "pg"`, re-run migrations. Solid Queue/Cache/Cable
   support PG natively.
4. **Multiple boxes.** Kamal supports multi-host. Pin sticky state (sessions,
   uploads) to a shared store (S3 for storage, Postgres for sessions).

Don't pre-optimize. Start on one SQLite box. Rebuild for scale when you have
scale.

---

## Rollback

```bash
bin/kamal rollback   # last release
bin/kamal app exec --interactive --reuse "bin/rails db:rollback STEP=1"
```

If a migration is irreversible (drops a column), you can't roll back the
schema — only the code. Plan for this by making migrations reversible when
practical, and writing a separate "tombstone" migration that drops columns
after a deploy gap.

---

## What's deliberately not configured

This app does *not* include:

- A CDN config (Cloudflare, etc.) — add at your DNS / Kamal proxy layer
- A CI pipeline — GitHub Actions / GitLab CI is the obvious add; your call
- Image processing service (libvips comes with `image_processing` gem)
- An admin dashboard (`Avo`, `ActiveAdmin`) — not needed if your domain has the right
  predicates

Add them as you need them, not before.
