module Post::Archivable
  extend ActiveSupport::Concern

  included do
    has_one :archival, class_name: "Post::Archival", dependent: :destroy
    scope :archived, -> { joins(:archival) }
  end

  def archived?
    archival.present?
  end

  def archive(by:)
    create_archival!(archiver: by)
  end

  def unarchive
    archival&.destroy
  end
end
