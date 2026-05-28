class Comment < ApplicationRecord
  belongs_to :post, touch: true
  belongs_to :author, class_name: "User"

  normalizes :body, with: -> { _1.strip }

  validates :body, presence: true

  scope :recent, -> { order(created_at: :desc) }

  after_create_commit -> { post.notify_watchers_later }
  after_create_commit -> { broadcast_append_later_to [post.account, post], target: ActionView::RecordIdentifier.dom_id(post, :comments) }
  after_destroy_commit -> { broadcast_remove_to [post.account, post] }

  def editable_by?(user)
    user == author
  end
end
