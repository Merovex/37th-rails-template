class Post < ApplicationRecord
  include Publishable, Archivable, Featurable, Commentable

  belongs_to :account
  belongs_to :author, class_name: "User"

  normalizes :title, with: -> { _1.strip }

  validates :title, presence: true

  scope :recent, -> { order(created_at: :desc) }
  scope :visible, -> { where.missing(:archival) }
  scope :authored_by, ->(user) { where(author: user) }

  def editable_by?(user)
    user == author
  end

  def notify_watchers_now
    Comment.where(post: self).find_each do |comment|
      next if comment.author_id == author_id
      # In a real app, deliver a notification to comment.author here.
    end
  end
end
