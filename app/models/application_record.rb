class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  before_create :assign_uuid_v7

  private
    def assign_uuid_v7
      self.id ||= Random.uuid_v7 if self.class.columns_hash["id"]&.type == :string
    end
end
