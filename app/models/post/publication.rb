class Post::Publication < ApplicationRecord
  self.table_name = "post_publications"

  belongs_to :post, touch: true
  belongs_to :publisher, class_name: "User"

  validates :published_at, presence: true
end
