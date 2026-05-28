# Variations: Reshaping the Reference App

The default app is a **multi-tenant SaaS**: shared database, path-based account
slugs (`/acme/posts`), `account_id` foreign keys, magic-link auth, users joined
to accounts.

That shape is one point in a space. This document captures the four most common
variations and how to reach each from the default, as concrete diffs — not as
separate codebases.

| Variation | Tenant model | Data isolation | Auth | Best for |
|---|---|---|---|---|
| **Default** | Account (org) | `account_id` FK in shared DB | Required, magic link | B2B SaaS, dashboards |
| **Single-tenant** | None | None | Required | Internal tools, in-house apps |
| **User-as-tenant** | User | `user_id` FK in shared DB | Required | Personal SaaS, journals, inboxes |
| **No tenancy** | None | None | Optional | Blogs, marketing, marketplaces |
| **Ephemeral shards** | Game / Room / Session | Separate DB per tenant | None or guest | Party games, escape rooms, watch-along apps |

---

## Variation 1: Single-tenant

> "Everyone in this app sees the same data. We just need login."

### Mental model

There is no `Account`. `User` is the unit of identity-and-permission. Authorization
shifts from "is this in my account" to "did I author this / am I allowed."

### What to delete

```
app/models/account.rb
lib/account_slug.rb
lib/account_slug/extractor.rb
config/initializers/middleware.rb
app/jobs/concerns/account_scoped.rb
```

In `app/jobs/application_job.rb`, drop the `prepend AccountScoped` line.

### What to modify

**`app/models/current.rb`** — drop `account` and the `with_account`/`without_account` helpers.

```ruby
class Current < ActiveSupport::CurrentAttributes
  attribute :session, :user, :user_agent, :ip_address, :request_id
  def identity; session&.identity; end
  def authenticated?; session.present?; end
end
```

**`app/models/user.rb`** — drop `belongs_to :account`. Identity and User can merge.

**`app/controllers/concerns/authentication.rb`** — delete `require_account`, `disallow_account_scope`. Drop the `before_action :require_account` line.

**`app/controllers/concerns/post_scoped.rb`** — `@post = Post.find(params[:post_id])`.

**`app/controllers/posts_controller.rb`** — replace every `Current.account.posts` with `Post`.

**Migrations** — drop `account_id` from `posts`, `users`, `webhooks`. (Or write a new migration to drop the columns if the schema is already deployed.)

**Routes** — no change. The slug lived in middleware, not routes.

### Trade-off

Simplest possible app. You can't host multiple orgs on one deployment, but you didn't want to.

---

## Variation 2: User-as-tenant

> "Each user has their own data. They never share with anyone."

Personal Kanban, private journal, individual inbox, single-person CRM.

### Mental model

`User` is the tenant. Every domain row has a `user_id`. There's no `Account`,
but scoping is real — you must not see another user's posts.

### What to delete

Same list as Variation 1.

### What to modify

**`app/controllers/concerns/post_scoped.rb`**:

```ruby
@post = Current.user.posts.find(params[:post_id])
```

**`app/controllers/posts_controller.rb`** — replace `Current.account.posts` with `Current.user.posts` throughout.

**Migrations** — `posts.author_id` becomes simply `posts.user_id`. Drop `account_id`. Add `add_index :posts, [:user_id, :created_at]`.

**`app/models/post.rb`** — `belongs_to :user` instead of `belongs_to :account` + `belongs_to :author`. Drop the `author` distinction.

### Trade-off

Still requires login. Authorization is now uniformly "is this row mine?" — no role / membership logic.

---

## Variation 3: No tenancy

> "Public blog. Public marketplace. Some users, but data is shared."

### Mental model

No scoping. Anyone (logged in or not) can read most things. Some actions require login, gated by simple authentication.

### What to delete

Same list as Variation 1, plus possibly `Identity` if you don't need a separate auth principal.

### What to modify

**`app/controllers/concerns/authentication.rb`** — flip the default. `before_action :allow_unauthenticated_access` everywhere, opt in to authentication on actions that need it:

```ruby
class PostsController < ApplicationController
  allow_unauthenticated_access only: %i[index show]
  before_action :require_authentication, only: %i[new create edit update destroy]
end
```

**Authorization** stays on the model: `Post#editable_by?(user)` already encodes it.

### Trade-off

You give up data isolation but you weren't trying to isolate. Combine with rate-limiting and CAPTCHA for write endpoints if anonymous.

---

## Variation 4: Ephemeral shards (party games, rooms, sessions)

> "Each Game / Room / Session is its own world. Join with a URL. Lives a few hours. Gone when done."

Examples that fit this shape:
- Party games (trivia, drawing, word-association)
- Watch-along sessions
- Online tabletop rooms
- Quiz hosts with audience codes
- Short-lived collaboration sessions
- Escape-room hubs
- Spectator-friendly tournaments

### Mental model

A **Game** (or Room, Session, etc.) is a separate database. The URL slug *is*
the access token. No ownership — anyone with the URL is a participant. State
inside the Game is rich; state outside (the catalog of which Games exist) is
tiny.

This is the same architecture **Once.com Campfire** uses for per-account
isolation: SQLite-per-tenant.

### Two databases, two base classes

```ruby
# app/models/master_record.rb
class MasterRecord < ActiveRecord::Base
  self.abstract_class = true
  connects_to database: { writing: :master }
end

# app/models/game_record.rb
class GameRecord < ActiveRecord::Base
  self.abstract_class = true
  # No connects_to — the middleware swaps connection per-request.
end
```

**In master DB:**
- `Game` (slug, name, created_at, finished_at)
- Optionally `Identity` + `Session` for players who want a stable name

**In each per-Game DB:**
- `Player` (id, identity_id NULL OK, display_name, joined_at)
- `Round`, `Move`, `Vote`, `ChatMessage`, whatever the game needs

### Middleware

Almost identical to the default. Two extra responsibilities: look up the Game in
the master DB, swap the AR connection.

```ruby
# lib/game_slug/extractor.rb
class GameSlug::Extractor
  PATTERN = /[a-z0-9][a-z0-9-]{3,40}/
  PATH_INFO_MATCH = /\A(\/(#{PATTERN}))/

  def initialize(app) = @app = app

  def call(env)
    request = ActionDispatch::Request.new(env)

    if (match = request.path_info.match(PATH_INFO_MATCH)) &&
       (game = Game.find_by(slug: match[2]))
      remainder = request.path_info.sub(match[1], "")
      request.engine_script_name = request.script_name = match[1]
      request.path_info = remainder.empty? ? "/" : remainder

      Current.with_game(game) do
        GameRecord.connected_to(shard: game.shard_key) { @app.call(env) }
      end
    else
      Current.without_game { @app.call(env) }
    end
  end
end
```

### Two ways to manage the per-Game databases

**A. Use [`active_record_tenanted`](https://github.com/basecamp/active_record_tenanted)** (recommended)

This is the 37signals gem extracted from Campfire / Once. It handles:
- Dynamic shard registration (no need to declare every Game in `database.yml`)
- Schema loading on first connection
- Connection pool management
- Migration runner per tenant

```ruby
# config/initializers/tenanted.rb
Rails.application.config.active_record_tenanted.tenants_directory = "storage/games"
Rails.application.config.active_record_tenanted.schema_path = "db/game_schema.rb"
Rails.application.config.active_record_tenanted.base_class = "GameRecord"
```

Then `Game.create!(slug: "trivia-night-42")` provisions
`storage/games/trivia-night-42.sqlite3`, loads `db/game_schema.rb` into it, and
makes the shard available.

**B. Manual sharding** (~150 lines)

If you want to understand or customize:

```ruby
class Game < MasterRecord
  after_create_commit :provision_database!
  after_destroy_commit :archive_database!

  def shard_key
    slug.to_sym
  end

  def database_path
    Rails.root.join("storage/games/#{slug}.sqlite3")
  end

  private
    def provision_database!
      ActiveRecord::Base.configurations.configurations << shard_config
      GameRecord.connects_to(shards: { shard_key => { writing: shard_key } })
      GameRecord.connected_to(shard: shard_key) do
        load Rails.root.join("db/game_schema.rb")
      end
    end

    def archive_database!
      FileUtils.mv(database_path, archive_path)
    end

    def shard_config
      ActiveRecord::DatabaseConfigurations::HashConfig.new(
        Rails.env, shard_key.to_s,
        adapter: "sqlite3", database: database_path.to_s
      )
    end
end
```

### What's preserved from the default app

- Path middleware (rename Account → Game)
- `Current` attributes
- Rich domain models with concerns
- State-as-records (a `Round::Closure` works exactly the same in a per-Game DB)
- Native CSS, Stimulus catalog, Turbo morphing
- Solid Queue/Cache/Cable (all live in master/system DBs, not per-Game)
- Tests with Minitest + fixtures

### What disappears

- `Account` model and the membership concept
- `account_id` columns (DB isolation replaces them)
- `belongs_to :account` everywhere
- The `require_account` filter — replaced with `require_game` (does this URL map to a real Game?) and optionally `require_player` (have you joined?)
- Per-tenant cookies (each Game's DB is isolated; cookies just need to know which Game)

### What appears

- `MasterRecord` / `GameRecord` abstract base classes
- `Player` model (per-Game) — distinct from `Identity` (master)
- A "join" action that creates a Player in the per-Game DB
- Optional: `Current.player` (the Player record in the current Game for the current Identity, if any)
- Background job for archiving / GC'ing finished Games

### Mailers and jobs

Jobs that touch per-Game data must record which Game they belong to. The
`AccountScoped` job concern becomes `GameScoped`:

```ruby
module GameScoped
  extend ActiveSupport::Concern

  prepended do
    attr_reader :game
    self.enqueue_after_transaction_commit = true
  end

  def initialize(...)
    super
    @game = Current.game
  end

  def serialize
    super.merge("game" => @game&.to_gid)
  end

  def deserialize(data)
    super
    @game = GlobalID::Locator.locate(data["game"]) if data["game"]
  end

  def perform_now
    if game
      Current.with_game(game) do
        GameRecord.connected_to(shard: game.shard_key) { super }
      end
    else
      super
    end
  end
end
```

### Real-time

Solid Cable broadcasts scope perfectly: `broadcast_to game` from inside the
per-Game DB, with `turbo_stream_from Current.game` in the view. Each Game's
spectators only see that Game's stream.

### Lifecycle

```ruby
# Create
game = Game.create!(name: "Friday Trivia")
# → storage/games/abcdef-1234.sqlite3 exists, schema loaded

# Join (anonymous)
GameRecord.connected_to(shard: game.shard_key) do
  Player.create!(display_name: params[:name])
end

# Finish
game.update!(finished_at: Time.current)
# Optionally archive after N days:
GamesCleanupJob.perform_later
```

### Trade-offs

**Wins**
- Total isolation — no risk of cross-Game data leaks
- Trivial backup (one file per Game)
- Trivial cleanup (delete one file)
- No `WHERE game_id = ?` on every query
- Each Game is a fresh, fast SQLite DB
- The schema can evolve per-Game version (older games keep old schemas)
- Easy to run thousands of concurrent Games on a single box

**Costs**
- No cross-Game queries without iterating files
- Master DB is the bottleneck for "list all Games"
- Connection pool management is more complex
- Per-Game migrations require iteration if the schema changes
- Solid Queue/Cache/Cable have to live in a "system" database, not per-Game

### Best practical pattern

Use `active_record_tenanted`. Don't roll connection management yourself unless
you have a specific reason. The gem encodes the patterns 37signals refined
through Campfire and Once.

---

## Picking a variation

```
Are different users meant to see different data?
├── No → Variation 3 (no tenancy)
├── Yes, each user sees their own → Variation 2 (user-as-tenant)
└── Yes, groups of users share → 
    Are these groups long-lived organizations?
    ├── Yes → Default (account-based SaaS)
    ├── No, ephemeral with URL-based access → Variation 4 (ephemeral shards)
    └── There are no groups; just one app → Variation 1 (single-tenant)
```

The Default and Variation 4 are the two architecturally distinct shapes. The
other three are simplifications of the Default — same idea, less machinery.

---

## What stays the same in every variation

Every pattern in `RAILS_CODE_STYLE.md` *except* multi-tenancy applies to every
variation:

- Rich domain models with concerns
- State as records, not booleans
- `params.expect`
- Model predicates for authorization
- Native CSS with cascade layers
- Reusable Stimulus catalog
- Turbo Streams + morphing
- Solid Queue / Cache / Cable
- Minitest + fixtures, no FactoryBot
- HMAC webhooks, SSRF protection
- ERB partials with explicit locals
- No service objects, no form objects, no Devise, no Pundit, no Sass, no Tailwind

The tenancy layer is the only thing that changes shape. Everything else is the
same regardless of which variation you pick.
