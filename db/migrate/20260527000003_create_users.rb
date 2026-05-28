class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users, id: :string do |t|
      t.references :identity, type: :string, null: false, foreign_key: true
      t.references :account, type: :string, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end

    add_index :users, [:identity_id, :account_id], unique: true
  end
end
