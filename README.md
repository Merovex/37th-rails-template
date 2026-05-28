# Post Reference App

A minimal Rails 8 application that demonstrates the transferable patterns from the
[unofficial 37signals coding style guide](https://github.com/marckohlbrugge/unofficial-37signals-coding-style-guide).

Every pattern in `RAILS_CODE_STYLE.md` is exercised here at least once. It is not a
product; it is the **executable version of the guide**. Fork it, rename `Post` to your
domain noun, and start cutting.

## Running it

```bash
bin/setup
bin/rails db:prepare db:seed
bin/dev          # starts server + Solid Queue worker via foreman
```

Then visit `http://localhost:3000/acme/posts` (the `/acme` prefix is the account slug;
see Multi-Tenancy below).

In development, the magic-link code is shown in the page flash on sign-in, so you
don't need a working SMTP server.

## Going further

This app is the *base* you build from. The following docs make it portable:

- [`CLAUDE.md`](CLAUDE.md) — rules for AI assistants extending the app. Read first if you're driving with Claude / Cursor / Copilot.
- [`docs/RUNBOOKS.md`](docs/RUNBOOKS.md) — step-by-step procedures: add a resource, add a state record, add a job, add a Stimulus controller, add a mailer, add a webhook event.
- [`docs/DECISIONS.md`](docs/DECISIONS.md) — decision trees for the common forks: concern vs PORO, boolean vs state record, sync vs job, add-a-gem vs write-it.
- [`docs/GLOSSARY.md`](docs/GLOSSARY.md) — project-specific terms (Identity, state record, touch chain, etc.) so the codebase stands alone.
- [`docs/VARIATIONS.md`](docs/VARIATIONS.md) — reshape the app: single-tenant, user-as-tenant, no tenancy, or ephemeral shards (party games, rooms, sessions). Pick a variation *before* writing code.
- [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) — Kamal, Litestream backups, the production checklist.

## What it demonstrates

| Pattern | Where to look |
|---|---|
| UUIDv7 primary keys | `app/models/application_record.rb`, all migrations |
| Path-based multi-tenancy | `lib/account_slug/extractor.rb`, `config/initializers/middleware.rb` |
| `Current` attributes | `app/models/current.rb` |
| Magic-link auth (~150 lines) | `app/models/{identity,magic_link,session}.rb`, `app/controllers/concerns/authentication.rb` |
| Rich domain model with concerns | `app/models/post.rb`, `app/models/post/{publishable,archivable,featurable,commentable}.rb` |
| State as records, not booleans | `app/models/post/{publication,archival,featuring}.rb` |
| CRUD-only, noun-based routes | `config/routes.rb` |
| Thin controllers + concerns | `app/controllers/posts_controller.rb`, `app/controllers/concerns/post_scoped.rb` |
| `params.expect` | every controller |
| Model predicates for authorization | `Post#editable_by?`, `Comment#editable_by?` |
| Touch chains for cache invalidation | `belongs_to :post, touch: true` in state records and comments |
| Turbo Streams + morphing | `app/views/posts/comments/create.turbo_stream.erb`, `<meta>` in layout |
| Stimulus catalog | `app/javascript/controllers/` — 11 reusable controllers |
| Native CSS, cascade layers, OKLCH | `app/assets/stylesheets/{reset,base,layout,components,utilities}.css` |
| Solid Queue job + tenant preservation | `app/jobs/concerns/account_scoped.rb`, `app/jobs/notify_watchers_job.rb` |
| Account-scoped ActionCable | `app/channels/application_cable/connection.rb`, `Comment` broadcasts |
| Webhooks: HMAC-SHA256 + SSRF guard | `app/models/webhook/delivery.rb` |
| Two-stage webhook job | `app/jobs/{fan_out_webhooks,deliver_webhook}_job.rb` |
| Minitest + fixtures | `test/` |

## Domain model

```
Account ─┬─< User ─┬─ Identity (auth principal)
         │        │    ├─ MagicLink
         │        │    └─ Session
         │
         ├─< Post ─┬─ Publication  (state: draft → published)
         │        ├─ Archival      (state: visible → archived)
         │        ├─ Featuring     (state: normal → featured, with reason)
         │        └─< Comment
         │
         └─< Webhook ─< Delivery
```

`Identity` is the global auth principal (one email = one identity). `User` is the
per-account profile. The same identity can have many users across many accounts.

## File layout

```
app/
├── assets/stylesheets/        # Native CSS, cascade layers
├── channels/                  # ActionCable, account-scoped broadcasts
├── controllers/
│   ├── concerns/              # Authentication, PostScoped
│   ├── posts_controller.rb
│   ├── posts/                 # Sub-resource controllers
│   │   ├── publications_controller.rb
│   │   ├── archivals_controller.rb
│   │   ├── featurings_controller.rb
│   │   └── comments_controller.rb
│   ├── sessions_controller.rb
│   └── sessions/magic_links_controller.rb
├── jobs/
│   ├── concerns/account_scoped.rb     # ActiveJob tenant preservation
│   ├── notify_watchers_job.rb         # Shallow job calling a model method
│   ├── fan_out_webhooks_job.rb        # Two-stage delivery: fan out
│   └── deliver_webhook_job.rb         # Two-stage delivery: per-target
├── javascript/controllers/    # Reusable Stimulus catalog
├── mailers/                   # Magic-link mailer
├── models/
│   ├── current.rb             # Request context
│   ├── account.rb / identity.rb / user.rb / magic_link.rb / session.rb
│   ├── post.rb
│   ├── post/                  # Concerns + state records
│   │   ├── publishable.rb / archivable.rb / featurable.rb / commentable.rb
│   │   └── publication.rb / archival.rb / featuring.rb
│   ├── comment.rb
│   └── webhook.rb / webhook/delivery.rb
└── views/                     # ERB partials with explicit locals

lib/account_slug/extractor.rb  # Path-based tenancy middleware
```

## What's intentionally absent

Following the guide's "what they avoid" list:

- No Devise. Magic-link auth in ~150 lines.
- No Pundit/CanCanCan. Model predicates checked in controllers.
- No service objects. Behavior on the model that owns it.
- No form objects. `params.expect` + model validations.
- No ViewComponent. ERB partials with explicit locals.
- No decorators or presenters. View helpers.
- No Sass/Tailwind. Native CSS with cascade layers.
- No RSpec. Minitest.
- No FactoryBot. Fixtures.
- No Sidekiq. Solid Queue (Rails 8 default).
- No Redis. Solid Queue/Cache/Cable backed by the same database.

## Caveats

- This is a teaching app. Production hardening (CSP headers, deeper rate limits,
  brakeman in CI, full SMTP setup, monitoring) is left as an exercise.
- The `User`/`Identity` split is shown but the multi-account-selector UI is not.
  After sign-in we redirect to the first account.
- SQLite is the only configured database. The patterns are DB-agnostic.

## License

Code is offered under the [O'Saasy License](https://github.com/marckohlbrugge/unofficial-37signals-coding-style-guide).
