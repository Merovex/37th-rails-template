# Runbooks

Step-by-step procedures for the most common extensions. Each runbook is a
mechanical sequence — if you find yourself improvising, stop and check the
[style guide](https://github.com/marckohlbrugge/unofficial-37signals-coding-style-guide)
or `docs/DECISIONS.md`.

---

## Add a resource

You want a new top-level domain model — say `Project`.

1. **Migration.** UUIDv7 PK, `account_id` FK, the columns you need, `null: false` on
   anything required, composite index on `[account_id, created_at]`.
   ```bash
   bin/rails generate migration CreateProjects
   ```
2. **Model.** Inherit from `ApplicationRecord`. `belongs_to :account`. `normalizes`
   for any string that should be cleaned. `validates` only for what the DB can't
   enforce.
3. **Concern composition (when the model grows).** If the model crosses ~80
   lines, split a concern into `app/models/project/<concept>.rb` and include it.
4. **Controller.** `class ProjectsController < ApplicationController`. Scope
   every lookup through `Current.account.projects.find(...)`. Use `params.expect`.
   Authorization via `head :forbidden unless @project.editable_by?(Current.user)`.
5. **Routes.** `resources :projects` in `config/routes.rb` — nothing custom unless
   you have a sub-resource (then see "Add a state record").
6. **Views.** `app/views/projects/{index,show,new,edit}.html.erb` and
   `_form.html.erb`, `_preview.html.erb` partials. Use `dom_id(project)` for IDs.
7. **Fixtures.** `test/fixtures/projects.yml`. Skip `id:` — Rails generates one
   from the fixture name.
8. **Tests.** `test/models/project_test.rb` for the core behaviors. Integration
   test only if there's a non-trivial flow.

---

## Add a state record

You want a state transition modeled as a row, not a boolean. Examples in this
app: `Post::Publication`, `Post::Archival`, `Post::Featuring`.

Use this when the transition has at least one of:
- Audit data (who did it, when, why)
- Reversibility (you want to undo by deleting the row)
- A timestamp distinct from `updated_at`
- Side effects worth a callback

### Adding `Post::Locking` as an example

1. **Migration.**
   ```ruby
   class CreatePostLockings < ActiveRecord::Migration[8.1]
     def change
       create_table :post_lockings, id: :string do |t|
         t.references :post, type: :string, null: false, foreign_key: true,
                              index: { unique: true }
         t.references :locker, type: :string, null: false,
                                foreign_key: { to_table: :users }
         t.text :reason
         t.timestamps
       end
     end
   end
   ```
2. **State record model.** `app/models/post/locking.rb`:
   ```ruby
   class Post::Locking < ApplicationRecord
     self.table_name = "post_lockings"
     belongs_to :post, touch: true
     belongs_to :locker, class_name: "User"
   end
   ```
3. **Concern on the parent.** `app/models/post/lockable.rb`:
   ```ruby
   module Post::Lockable
     extend ActiveSupport::Concern

     included do
       has_one :locking, class_name: "Post::Locking", dependent: :destroy
       scope :locked, -> { joins(:locking) }
     end

     def locked?       = locking.present?
     def lock(by:, reason: nil)
       create_locking!(locker: by, reason: reason)
     end
     def unlock        = locking&.destroy
   end
   ```
4. **Compose into Post.** Add `Lockable` to the `include` list in `app/models/post.rb`.
5. **Sub-resource controller.** `app/controllers/posts/lockings_controller.rb`:
   ```ruby
   class Posts::LockingsController < ApplicationController
     include PostScoped

     def create
       @post.lock(by: Current.user, reason: params[:reason])
       redirect_to @post
     end

     def destroy
       @post.unlock
       redirect_to @post
     end
   end
   ```
6. **Route.** Inside `resources :posts do ... end`:
   ```ruby
   resource :locking, only: %i[create destroy], controller: "posts/lockings"
   ```
   And the polymorphic resolver at the top level:
   ```ruby
   resolve("Post::Locking") { |locking| [locking.post, :locking] }
   ```
7. **Test.** `assert_difference "Post::Locking.count", 1 do post.lock(by: user) end`.

The pattern: state record + concern + sub-resource controller. Always three
files.

---

## Add a Stimulus controller

The catalog in `app/javascript/controllers/` should grow only when nothing
existing fits. Before adding, check if `toggle-class`, `auto-submit`, `dialog`,
etc. can be composed.

1. **File.** `app/javascript/controllers/my_thing_controller.js`. The filename
   becomes `data-controller="my-thing"`.
2. **Shape.**
   ```javascript
   import { Controller } from "@hotwired/stimulus"

   // data-controller="my-thing"
   // data-my-thing-foo-value="bar"
   export default class extends Controller {
     static values = { foo: String }
     static targets = ["item"]

     connect() { /* ... */ }
     disconnect() { /* clean up listeners */ }
   }
   ```
3. **Rules.** Single purpose. Configurable via values/classes — no hardcoded strings.
   No reference to other controllers. Communicate via events (`this.dispatch("name")`).

Importmap picks the file up automatically via `pin_all_from "app/javascript/controllers"`
in `config/importmap.rb`.

---

## Add a job

1. **File.** `app/jobs/my_thing_job.rb`. Inherit from `ApplicationJob`.
2. **Shape.**
   ```ruby
   class MyThingJob < ApplicationJob
     queue_as :default
     retry_on Net::OpenTimeout, wait: :polynomially_longer, attempts: 5

     def perform(thing)
       thing.do_the_thing_now
     end
   end
   ```
3. **Shallow jobs only.** The job calls a model method. Business logic lives on
   the model.
4. **Wrapper on the model.**
   ```ruby
   def do_the_thing_later
     MyThingJob.perform_later(self)
   end
   ```
5. **Enqueue after commit.** ActiveJob is configured with
   `enqueue_after_transaction_commit = true` via `AccountScoped`. You don't need
   to opt in per-job.
6. **Tenant preservation is automatic.** The `AccountScoped` concern prepended
   to `ActiveJob::Base` captures `Current.account` at enqueue and restores it on
   perform. Don't pass `account` as an argument.

Run the worker locally with `bin/dev` (Procfile.dev starts `bin/jobs`).

---

## Add a mailer

1. **File.** `app/mailers/welcome_mailer.rb` extending `ApplicationMailer`.
2. **Action.**
   ```ruby
   def hello(user)
     @user = user
     mail to: @user.email_address, subject: "Hi"
   end
   ```
3. **Templates.** Both HTML and text:
   - `app/views/welcome_mailer/hello.html.erb`
   - `app/views/welcome_mailer/hello.text.erb`
4. **Multi-tenant URL options.** If the mailer links to tenanted URLs, set
   `default_url_options` in a `before_action` from `Current.account.slug`.
5. **Deliver later.**
   ```ruby
   WelcomeMailer.hello(user).deliver_later
   ```
6. **Preview.** `test/mailers/previews/welcome_mailer_preview.rb` — visible at
   `/rails/mailers/welcome_mailer/hello` in development.

---

## Add a webhook event

The two-stage delivery (`FanOutWebhooksJob` → `DeliverWebhookJob`) is in place.
To add a new event:

1. **Trigger** — on the model that owns the event, after the relevant commit:
   ```ruby
   after_create_commit -> {
     FanOutWebhooksJob.perform_later("post.published", { id:, slug: post.slug })
   }
   ```
2. **Subscribe.** A `Webhook` row has an `event_types` string. Make sure your
   new event name is in the list (or use a wildcard match).
3. **Signing.** The HMAC-SHA256 signing is on `Webhook::Delivery`. No changes
   needed.
4. **SSRF protection** is in `Webhook::Delivery#safe_to_deliver?`. New event,
   same guard.

---

## Add real-time updates

Already wired for comments. For a new model:

1. **In the model**, after the relevant commit:
   ```ruby
   after_create_commit  -> { broadcast_append_later_to [post.account, post], target: "..." }
   after_destroy_commit -> { broadcast_remove_to [post.account, post] }
   ```
2. **In the view** (the one that should receive updates):
   ```erb
   <%= turbo_stream_from Current.account, @post %>
   ```
3. **Account-scoped is mandatory.** Always include `Current.account` in the
   broadcast key to prevent cross-tenant leaks.

---

## Add a Current attribute

If you find yourself passing the same value through three layers, it's a
`Current` candidate.

1. Add to `app/models/current.rb`:
   ```ruby
   attribute :timezone
   ```
2. Set it in `ApplicationController` from a cookie, header, or session.
3. Read it via `Current.timezone` anywhere. Don't pass it as an argument.

Don't put model state in `Current`. Only request-scoped context: tenant, user,
session, locale, timezone, request ID, IP.

---

## Add a feature flag (don't, usually)

The style guide says: avoid feature flags. Fix root causes, ship behind a
deployment. If you must, gate inside the model with a predicate:

```ruby
def commenting_enabled?
  account.created_at < 1.month.ago
end
```

Not a flag column. Not a Flipper. A predicate on the relevant record.

---

## Update the schema

1. **Always a new migration.** Never edit an old migration that's been deployed.
2. **`null: false` on required columns** — enforce at the DB.
3. **Composite indexes** for query patterns you'll actually use.
4. **`add_foreign_key`** for every belongs_to.
5. **Touchable parents** — when adding a `belongs_to` from a child to a parent
   that has cached fragments, add `touch: true`.

---

## Run tests

```bash
bin/rails test                  # everything
bin/rails test test/models      # just models
bin/rails test test/models/post_test.rb:14   # one test
```

For system tests (browser-driven), you'll need `bin/rails test:system` and a
local Chrome/Firefox. None are included by default — add them only if you have
a JS-dependent flow that can't be reached through integration tests.

---

## Common mistakes

- **Passing `Current.account` to a job.** Don't. The `AccountScoped` concern handles it.
- **Putting business logic in a controller.** Move it to the model.
- **Adding a boolean column for a state.** Use a state record.
- **Reaching for a service object.** Behavior on the model that owns it.
- **`params.require(:post).permit(:title)`.** Use `params.expect(post: [:title])`.
- **Hardcoded strings in Stimulus.** Use `static values = {}`.
- **Cross-tenant data exposure.** Always scope through `Current.account.foo.find(...)`.
- **Skipping the touch chain.** State records and comments should `touch: true`.
