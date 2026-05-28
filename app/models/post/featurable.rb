module Post::Featurable
  extend ActiveSupport::Concern

  included do
    has_one :featuring, class_name: "Post::Featuring", dependent: :destroy
    scope :featured, -> { joins(:featuring) }
  end

  def featured?
    featuring.present?
  end

  def feature(by:, reason: nil)
    create_featuring!(curator: by, reason: reason)
  end

  def unfeature
    featuring&.destroy
  end
end
