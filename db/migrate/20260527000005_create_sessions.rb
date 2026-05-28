class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions, id: :string do |t|
      t.references :identity, type: :string, null: false, foreign_key: true
      t.string :user_agent
      t.string :ip_address
      t.timestamps
    end
  end
end
