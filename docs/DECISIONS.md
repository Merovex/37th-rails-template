# Decisions

Decision trees for the most common forks. Each entry: what you're choosing
between, when to pick each, the heuristic.

---

## Concern vs PORO vs model

```
Does the behavior persist or query data?
├── No  → PORO (plain Ruby object in app/models/ or app/services/-ish)
│         Examples: Filter, Importer, formatter
└── Yes →
    Is it shared across multiple models?
    ├── No  → Method on the model itself
    └── Yes → Concern in app/models/concerns/ (cross-cutting)
              OR app/models/<entity>/<capability>.rb (model-specific composition)
```

Never reach for "service object." If you're tempted, the behavior belongs on a
model. If the model doesn't exist yet, create it.

PORO examples in this style: `Filter` (compose query params into a scope),
`Code` (utility module), value objects via `Data.define`.

---

## Boolean column vs state record

```
Does the transition need at least one of these?
- Audit (who, when)
- Reversibility (undo by deleting)
- A distinct timestamp
- A side effect callback
- A reason / payload

├── None    → Boolean column. e.g. `users.email_verified`
└── Any     → State record. e.g. Post::Archival
```

When in doubt: state record. The boolean has nowhere to go if requirements grow;
the state record absorbs them.

Examples that should be state records, not booleans:
- "Closed" / "Reopened" — Closure
- "Published" / "Unpublished" — Publication
- "Approved" / "Rejected" — Approval
- "Archived" — Archival

Examples that should stay booleans:
- `email_verified` (one-way, no audit needed)
- `terms_accepted_at` (a timestamp suffices)
- `active` on configuration rows (no audit needed)

---

## Synchronous vs background job

```
Is the work fast (<50ms) and the user waiting for the result?
├── Yes → Synchronous, in the request cycle
└── No  → Background job
          Pattern: model.do_thing_later → DoThingJob.perform_later(model)
                   model.do_thing_now   → actual work
```

If you're inside a controller calling something that takes >100ms, it's
already a job — even if the test feels easier inline.

---

## Concern vs base class

```
Is the behavior optional per-model?
├── Yes → Concern (mix in only where needed)
└── No  → Base class
          Examples: ApplicationRecord, ApplicationController, MasterRecord, GameRecord
```

Concerns are for *horizontal* sharing across siblings. Base classes are for
*vertical* contracts every descendant must honor.

Avoid deep base-class hierarchies. Two layers (ApplicationRecord →
MasterRecord) is the limit.

---

## Helper vs partial vs Stimulus

```
What kind of presentation logic?
├── A bit of HTML that needs locals  → Partial
├── A repeated HTML snippet with one var → Helper
└── Behavior triggered by user interaction → Stimulus controller
```

Don't reach for a decorator or presenter library. The view layer has all the
seams you need.

---

## Add a gem vs write it

```
How much code would it replace?
├── < ~150 lines and well-understood    → Write it
├── 150–500 lines, low maintenance burden → Probably write it (the dependency
│                                            cost compounds)
└── > 500 lines or domain expertise (cryptography, HTTP/2, image processing)
     → Use a gem. Pick the smallest one that works.

Before adding:
1. Does vanilla Rails have this?
2. Is the complexity worth the dependency?
3. Will we maintain this gem if it goes unmaintained?
4. Does it make the codebase harder to understand?
```

Gems that have made the cut in 37signals projects: `solid_queue`, `solid_cache`,
`solid_cable`, `turbo-rails`, `stimulus-rails`, `propshaft`, `kamal`, `bcrypt`,
`image_processing`, `prosopite`.

Things they wrote instead of taking a gem: Devise (custom magic-link),
Pundit/CanCanCan (model predicates), Sidekiq (Solid Queue), Tailwind (native CSS).

---

## Touch chain vs explicit cache busting

```
Does this child's change affect a cached fragment of the parent?
├── Yes → `belongs_to :parent, touch: true`
└── No  → Don't add touch
```

Touch chains propagate updates automatically. The downside: every write hits
the parent's `updated_at`, which can be noisy. Mostly fine.

---

## Authorization location

```
Where to check "can this user do X?"
├── Model:      `record.editable_by?(user)` returns boolean
├── Controller: `head :forbidden unless record.editable_by?(Current.user)`
└── View:       Hide the button if the user can't do it
                `<% if @post.editable_by?(Current.user) %>...<% end %>`
```

The model is the *source of truth*. Controllers enforce. Views adapt.

Never:
- A policy class (Pundit-style)
- A separate `Permission` model unless permissions are user-configurable
- Role-checking strings (`if user.role == "admin"`) — encode the predicate

---

## Validation: DB vs model vs both

```
What's being enforced?
├── Presence / type / uniqueness     → DB level (null: false, type, unique index)
├── Format / range / business rule   → Model validation
└── Always both for required columns → DB null: false + model `validates ... presence: true`
                                       (rare; DB is authoritative)
```

Keep model validations minimal. The DB constraints are the real guard; model
validations exist to surface errors before the round-trip.

---

## Real-time: broadcast vs poll vs request

```
How fresh does this need to be?
├── Sub-second           → Turbo Stream broadcast over Action Cable
├── 10s–60s              → Periodic Turbo Frame refresh
└── On user action only  → Standard request/response
```

Broadcasts are powerful but operational. Don't add real-time updates unless
the use case justifies the connection overhead.

---

## Single PR vs split PRs

```
What's the diff?
├── One refactor across many files (rename, signature change) → Single PR
├── Multiple independent changes that happen to be near each other → Split
└── Risky migration + behavioral change → Split (migration alone first)
```

The 37signals preference is for cohesive PRs that read as one thought.
Don't artificially split a refactor into "atomic" commits. Don't bundle
unrelated changes either.

---

## Where business logic lives

```
What does the function depend on?
├── A single record  → Method on that model
├── Multiple records → Method on the most central one (often a parent)
├── Cross-domain     → New model representing the operation (Command, Workflow)
└── Pure functions   → Module method (e.g. `Code.generate`)
```

If you can name the model that owns the behavior, you've solved the problem.
If you can't, the model probably needs to exist.

---

## Tests: model vs controller vs system

```
What are you verifying?
├── Behavior of a single object       → Model test
├── Request→response wiring           → Controller / integration test
└── A flow that needs JavaScript      → System test (browser-driven)
```

Default to model tests. Add controller tests for non-trivial routing or
parameter handling. Add system tests only when the user-facing flow
genuinely depends on JS.

---

## When you don't see your decision here

Look at how the existing code handled a similar fork. If the pattern is
inconsistent, follow the most recent example. If there's no example,
the style guide's general principles apply:

- **Vanilla Rails first.**
- **Earn your abstractions.**
- **Write-time over read-time.** Optimize for clarity at the point of action.
- **Database over ActiveRecord** for bulk operations.
- **Explicit over clever.**
- **Positive names.** `visible?` not `not_hidden?`.
