class CreateMagicLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :magic_links, id: :string do |t|
      t.references :identity, type: :string, null: false, foreign_key: true
      t.string :code, null: false
      t.integer :purpose, null: false, default: 0
      t.datetime :expires_at, null: false
      t.timestamps
    end

    add_index :magic_links, :code, unique: true
    add_index :magic_links, :expires_at
  end
end
