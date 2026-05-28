Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # Unauthenticated, non-tenanted routes
  resource :session, only: %i[new create destroy] do
    resource :magic_link, only: %i[new create], controller: "sessions/magic_links"
  end

  # Tenanted routes — middleware strips the slug prefix into SCRIPT_NAME
  resources :posts do
    resource :publication, only: %i[create destroy], controller: "posts/publications"
    resource :archival,    only: %i[create destroy], controller: "posts/archivals"
    resource :featuring,   only: %i[create destroy], controller: "posts/featurings"
    resources :comments,   only: %i[create destroy], controller: "posts/comments"
  end

  # Polymorphic URL helpers for state records: [post, :publication] → /posts/:id/publication
  resolve("Post::Publication") { |publication| [publication.post, :publication] }
  resolve("Post::Archival")    { |archival|    [archival.post, :archival] }
  resolve("Post::Featuring")   { |featuring|   [featuring.post, :featuring] }

  root "posts#index"
end
