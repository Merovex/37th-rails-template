# Glossary

Project-specific terms that appear in the code without definition. If you've
read the upstream [style guide](https://github.com/marckohlbrugge/unofficial-37signals-coding-style-guide)
you'll recognize most of these. Listed here so the codebase stands alone.

---

### Account

The tenant. A logical grouping of users and data, addressed by a URL slug
(`/acme/...`). Every domain row scoped to a tenant has `account_id`.

In the default app, an `Account` is created explicitly (no self-serve signup
flow). In ephemeral-shard variations it might be a Game, Room, or Session — see
`VARIATIONS.md`.

### Identity

The global authentication principal. One human, one identity. Identified by
`email_address`. An identity may belong to multiple accounts via multiple `User`
records.

Distinct from `User` because the same person logging in stays the same identity
across accounts, but is a different user in each.

### User

The per-account profile of an identity. `User belongs_to :identity, :account`.
A user holds account-scoped state (display name, role, preferences) without
polluting the identity record.

If your app is single-tenant or has no account model, `User` and `Identity`
merge.

### Session

A signed authentication token persisted as an AR row, referenced by a signed
cookie. `Session belongs_to :identity`. We use `Session.find_signed(cookie)`
rather than reading a raw ID — Rails handles the signing.

### MagicLink

A short-lived (15 min) one-time-use 6-digit code emailed to an identity.
Consuming the code (`MagicLink.consume(code)`) destroys the row and starts a
session.

### State record

A row whose **existence** represents a state, rather than a boolean column.
Examples in this app:
- `Post::Publication` — exists ⇔ the post is published
- `Post::Archival` — exists ⇔ the post is archived
- `Post::Featuring` — exists ⇔ the post is featured

State records always:
- `belongs_to :parent, touch: true` (cache invalidation)
- Live in `app/models/<parent>/<state>.rb`
- Use `self.table_name = "<parent>_<plural>"`
- Are surfaced on the parent via a concern (`Publishable`, `Archivable`)

Benefits over boolean columns: audit trail (who, when, why), undo by deletion,
no column sprawl, queries like `Post.joins(:publication)`.

### Concern (model concern)

A module that ships behavior into a model. Lives in
`app/models/<entity>/<capability>.rb`. Pattern:

```ruby
module Post::Publishable
  extend ActiveSupport::Concern

  included do
    has_one :publication, dependent: :destroy
    scope :published, -> { joins(:publication) }
  end

  def published? = publication.present?
  def publish(by:) = create_publication!(publisher: by, published_at: Time.current)
end
```

Concerns should be 50–150 lines. If a concern grows beyond that, it's two
concerns. If it stays under 50, it might just be three methods on the model.

### Concern (controller concern)

Same idea for controllers: shared `before_action`s, helper methods, class-level
DSL. Lives in `app/controllers/concerns/`. Examples in this app:
`Authentication`, `PostScoped`.

### Scope (model scope)

A class-level method returning an `ActiveRecord::Relation`. Reads better than
inline `where` clauses, lets you chain. Positive names: `scope :visible` not
`scope :not_archived`.

### Touch chain

When a child record changes, the parent's `updated_at` updates too, cascading
to that parent's parent. Set up with `belongs_to :parent, touch: true`. Used
to invalidate fragment caches automatically.

In this app: `Comment` touches its `Post`; state records (`Publication`,
`Archival`, `Featuring`) touch their `Post`. So `cache @post` in a view
invalidates whenever any of these change.

### `Current` attributes

A Rails primitive (`ActiveSupport::CurrentAttributes`) that holds
request-scoped context. Cleared between requests automatically. We use it for
`account`, `user`, `session`, `request_id`, `user_agent`, `ip_address`.

Don't put model state here. Only request context.

### `params.expect`

Strong parameters' modern API (Rails 7.1+). Replaces
`params.require(:post).permit(:title, :body)` with
`params.expect(post: [:title, :body])`. Same intent, less ceremony.

### Sub-resource controller

A controller for a state record or relationship, addressed as a singular
nested resource: `Posts::PublicationsController`, `POST /posts/:post_id/publication`.

In routes:
```ruby
resources :posts do
  resource :publication, only: %i[create destroy], controller: "posts/publications"
end
```

The pattern: every state transition is a `create`/`destroy` on a noun-named
sub-resource. "Publish" is `PublicationsController#create`. "Unpublish" is
`PublicationsController#destroy`. No custom verbs.

### `dom_id`

`dom_id(post)` → `"post_<id>"`. `dom_id(post, :preview)` → `"preview_post_<id>"`.
Use for HTML IDs in partials so Turbo Stream targets stay consistent.

### Turbo Stream

Server-rendered HTML wrapped in `<turbo-stream>` tags that mutate the DOM
when received. Sent via `format.turbo_stream` after a controller action, or
broadcast via ActionCable for real-time updates.

### Turbo morphing

A page-refresh strategy where Turbo diffs the new HTML against the live DOM
and applies only the changes. Preserves scroll position, focus, form state.
Enabled with `<meta name="turbo-refresh-method" content="morph">`.

### Solid Queue / Cache / Cable

Database-backed replacements for Sidekiq (queue), Memcached/Redis (cache), and
Redis (Action Cable backend). Ship with Rails 8. Live in separate SQLite files
in this app, matching production multi-database config.

### `AccountScoped` job concern

A module prepended to `ActiveJob::Base` that captures `Current.account` at
enqueue and restores it on perform. Why: jobs run outside the request cycle
and would otherwise lose tenant context. Path: `app/jobs/concerns/account_scoped.rb`.

### Shallow job

A background job that does one thing: call a model method. The business logic
lives on the model. Pattern:

```ruby
# Job
def perform(post)
  post.notify_watchers_now
end

# Model
def notify_watchers_later
  NotifyWatchersJob.perform_later(self)
end
def notify_watchers_now
  # actual work
end
```

The `_later` / `_now` naming makes the async boundary explicit at the call site.

### Two-stage webhook delivery

Fan-out / deliver split:
1. `FanOutWebhooksJob` — finds all webhooks subscribed to an event, enqueues
   one delivery job per webhook.
2. `DeliverWebhookJob` — single delivery with HMAC signing, SSRF check, retry.

Lets you retry one failed delivery without re-delivering to others.

### HMAC-SHA256 webhook signature

`X-Webhook-Signature: t=<timestamp>,v1=<digest>` where
`digest = HMAC-SHA256(secret, "<timestamp>.<payload_json>")`. Lets the
receiver verify the request came from you and isn't a replay.

### SSRF (Server-Side Request Forgery) protection

When the app makes outbound HTTP (webhook delivery), the target URL might
resolve to a private IP (`127.0.0.1`, `10.0.0.0/8`, etc.) — letting an attacker
trick your server into hitting internal services. We resolve the host and
block private/loopback/link-local IP ranges before making the request. See
`Webhook::Delivery#safe_to_deliver?`.

### UUIDv7

A 128-bit UUID with a time-ordered prefix. Sorts roughly by creation time
(better B-tree locality than random UUIDs), but still globally unique. Ruby
3.3+ has `Random.uuid_v7`. Generated in `ApplicationRecord#assign_uuid_v7`.

### Path-based multi-tenancy

URL-prefix tenancy: `/acme/posts` vs `/globex/posts`. The slug is extracted by
middleware (`AccountSlug::Extractor`), `Current.account` is set, and routes
behave as if there were no prefix at all (the middleware moves it from
`PATH_INFO` to `SCRIPT_NAME`).

Alternatives: subdomain-based, header-based, database-per-tenant (see
`VARIATIONS.md` for the last).
