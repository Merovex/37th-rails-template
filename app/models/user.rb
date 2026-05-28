class User < ApplicationRecord
  belongs_to :identity
  belongs_to :account

  has_many :posts, foreign_key: :author_id, dependent: :destroy
  has_many :comments, foreign_key: :author_id, dependent: :destroy

  delegate :email_address, to: :identity

  normalizes :name, with: -> { _1.strip }

  validates :name, presence: true
end
