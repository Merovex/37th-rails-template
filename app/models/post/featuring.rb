class Post::Featuring < ApplicationRecord
  self.table_name = "post_featurings"

  belongs_to :post, touch: true
  belongs_to :curator, class_name: "User"

  normalizes :reason, with: -> { _1&.strip.presence }
end
