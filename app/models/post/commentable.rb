module Post::Commentable
  extend ActiveSupport::Concern

  included do
    has_many :comments, -> { order(created_at: :asc) }, dependent: :destroy
  end

  def commentable_by?(user)
    !archived? && user.account_id == account_id
  end
end
