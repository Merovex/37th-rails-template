class Post::Archival < ApplicationRecord
  self.table_name = "post_archivals"

  belongs_to :post, touch: true
  belongs_to :archiver, class_name: "User"
end
