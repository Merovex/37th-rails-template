class Account < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :webhooks, dependent: :destroy

  normalizes :slug, with: -> { _1.strip.downcase }
  normalizes :name, with: -> { _1.strip }

  validates :slug, presence: true, uniqueness: true,
    format: { with: /\A#{AccountSlug::PATTERN}\z/ }
  validates :name, presence: true

  def to_param = slug
end
