acme = Account.find_or_create_by!(slug: "acme") { |a| a.name = "Acme Corp" }
globex = Account.find_or_create_by!(slug: "globex") { |a| a.name = "Globex" }

alice = Identity.find_or_create_by!(email_address: "alice@example.com")
bob   = Identity.find_or_create_by!(email_address: "bob@example.com")

alice_user = User.find_or_create_by!(identity: alice, account: acme) { |u| u.name = "Alice" }
bob_user   = User.find_or_create_by!(identity: bob,   account: acme) { |u| u.name = "Bob" }
_alice_at_globex = User.find_or_create_by!(identity: alice, account: globex) { |u| u.name = "Alice (Globex)" }

if acme.posts.none?
  welcome = acme.posts.create!(author: alice_user, title: "Welcome to the reference app",
    body: "This post demonstrates the 37signals patterns: rich domain models, state-as-records, " \
          "magic-link auth, native CSS, and more. Edit me!")
  welcome.publish(by: alice_user)
  welcome.feature(by: alice_user, reason: "First post")
  welcome.comments.create!(author: bob_user, body: "Looks great!")

  acme.posts.create!(author: alice_user, title: "An unpublished draft",
    body: "Drafts are posts without a Post::Publication record. Click 'Publish' to flip the state.")
end

puts "Seeded #{Account.count} accounts, #{Identity.count} identities, #{User.count} users, #{Post.count} posts"
puts "Visit http://localhost:3000/acme/posts after signing in as alice@example.com"
