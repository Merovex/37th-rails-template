# CLAUDE.md

This file is the first thing AI assistants (Claude Code, Cursor, etc.) should read
when working in this repository. It states the rules. Specific patterns live in
`docs/` and in the upstream [Rails Code Style Guide](https://github.com/marckohlbrugge/unofficial-37signals-coding-style-guide).

## What this app is

A Rails 8 reference app demonstrating 37signals' transferable patterns. The
domain is intentionally generic: `Account` + `Post` + state records
(`Publication`, `Archival`, `Featuring`) + `Comment`. The goal is to make every
pattern legible by example.

When extending: keep the domain generic unless the user has asked for a specific
business model. Don't introduce business logic the user hasn't asked for.

## Rules (non-negotiable)

These come from the upstream style guide. Don't litigate them — apply them.

### Always

- **Vanilla Rails first.** Reach for the framework before reaching for a gem.
- **Rich domain models.** Behavior belongs on the model it describes.
- **State as records, not booleans.** A "closure," "publication," "featuring"
  is a row with `belongs_to :parent, touch: true`, not a boolean column.
- **`params.expect`**, not `params.require(...).permit(...)`.
- **Model predicates for authorization.** `record.editable_by?(user)` checked
  in the controller with `head :forbidden unless ...`. No policy objects.
- **Thin controllers.** Under ~20 lines per action. Push behavior to the model.
- **Concerns for horizontal sharing** (50–150 lines each), `app/models/<entity>/<concern>.rb`.
- **Touch chains.** `belongs_to :parent, touch: true` on state records and
  comments to invalidate parent caches.
- **Native CSS only.** Cascade layers, OKLCH, BEM-ish class names. No Sass,
  PostCSS, Tailwind.
- **Minitest + fixtures.** No RSpec, no FactoryBot.
- **ERB partials with explicit locals.** No ViewComponent, no decorators.
- **`Current.account` scoping** in every controller lookup
  (`Current.account.posts.find(params[:id])`).

### Never

- **No service objects.** If you're tempted, the behavior belongs on a model.
- **No form objects.** Use `params.expect` plus model validations.
- **No Devise, Pundit, CanCanCan.** The auth and authorization patterns are in-repo.
- **No `default_scope` for tenancy.** Explicit scoping is defense in depth.
- **No soft deletes.** Delete the row. If you need history, that's a state record.
- **No Sidekiq / Redis.** Solid Queue / Cache / Cable.
- **No Devise-style `current_user` helper.** Use `Current.user` directly.
- **No backwards-compat shims.** Change the code; remove the old.
- **No explanatory comments for what the code does.** Only comments for *why*
  when the why is non-obvious.

## How to add things

For procedural how-tos, see [`docs/RUNBOOKS.md`](docs/RUNBOOKS.md). Common tasks:

- Add a new resource → `RUNBOOKS.md#add-a-resource`
- Add a state record (closure/publication/etc.) → `RUNBOOKS.md#add-a-state-record`
- Add a Stimulus controller → `RUNBOOKS.md#add-a-stimulus-controller`
- Add a background job → `RUNBOOKS.md#add-a-job`
- Add a mailer → `RUNBOOKS.md#add-a-mailer`
- Add a webhook event → `RUNBOOKS.md#add-a-webhook-event`

## How to decide

For decision trees on common forks, see [`docs/DECISIONS.md`](docs/DECISIONS.md):

- Concern vs PORO vs model
- Boolean column vs state record
- Synchronous vs background job
- Add gem vs write code

## Vocabulary

For project-specific terms (Identity, state record, touch chain, concern shape),
see [`docs/GLOSSARY.md`](docs/GLOSSARY.md).

## Variations on the default shape

The default shape is multi-tenant SaaS. If the user wants single-tenant,
user-as-tenant, public, or ephemeral shards (party games, rooms, sessions),
see [`docs/VARIATIONS.md`](docs/VARIATIONS.md) for the diff and pick the
matching shape *before* writing code.

## File map

```
app/
├── assets/stylesheets/        Native CSS, cascade layers (reset/base/layout/components/utilities)
├── channels/                  ActionCable, account-scoped connections
├── controllers/
│   ├── concerns/              Authentication, PostScoped
│   ├── posts_controller.rb    Thin CRUD
│   ├── posts/                 State-record sub-resource controllers
│   ├── sessions_controller.rb
│   └── sessions/magic_links_controller.rb
├── jobs/
│   ├── concerns/account_scoped.rb       ActiveJob tenant preservation
│   ├── notify_watchers_job.rb           Shallow job → model method
│   └── {fan_out,deliver}_webhook_job.rb Two-stage webhook delivery
├── javascript/controllers/    11 reusable Stimulus controllers
├── mailers/                   ApplicationMailer + MagicLinkMailer
├── models/
│   ├── application_record.rb  UUIDv7 ID generation
│   ├── current.rb             Request context
│   ├── account.rb / identity.rb / user.rb / magic_link.rb / session.rb
│   ├── post.rb                Composes concerns
│   ├── post/                  Concerns + state records
│   ├── comment.rb
│   └── webhook.rb + webhook/delivery.rb
└── views/                     ERB partials with explicit locals

config/
├── routes.rb                  CRUD-only, noun-based, scope module:, resolve(:type)
├── database.yml               Multi-DB: primary + queue + cache + cable
├── cable.yml                  Solid Cable in all envs
└── initializers/middleware.rb Mounts GameSlug::Extractor

lib/
└── account_slug/extractor.rb  Path-based tenancy middleware

docs/                          Variations, runbooks, decisions, glossary
test/                          Minitest + fixtures (no factories)
```

## When in doubt

1. Look for the pattern in `app/` — there's almost certainly a precedent.
2. Look in `docs/RUNBOOKS.md`.
3. Look in the upstream style guide.
4. Ask the user.

Do not invent a new pattern when an existing one fits. Do not introduce a gem,
service object, form object, presenter, or decorator without explicit approval.
