class Webhook < ApplicationRecord
  belongs_to :account
  has_many :deliveries, class_name: "Webhook::Delivery", dependent: :destroy

  has_secure_token :secret, length: 36

  normalizes :url, with: -> { _1.strip }

  validates :url, presence: true, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]) }

  scope :active, -> { where(active: true) }
  scope :subscribed_to, ->(event) { where("event_types LIKE ?", "%#{event}%") }
end
