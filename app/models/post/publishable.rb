module Post::Publishable
  extend ActiveSupport::Concern

  included do
    has_one :publication, class_name: "Post::Publication", dependent: :destroy
    scope :published, -> { joins(:publication) }
    scope :drafts, -> { where.missing(:publication) }
  end

  def published?
    publication.present?
  end

  def draft?
    !published?
  end

  def publish(by:)
    transaction do
      create_publication!(publisher: by, published_at: Time.current)
      notify_watchers_later
    end
  end

  def unpublish
    publication&.destroy
  end

  def notify_watchers_later
    NotifyWatchersJob.perform_later(self)
  end
end
