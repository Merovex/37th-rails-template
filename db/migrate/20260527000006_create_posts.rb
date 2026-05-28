class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts, id: :string do |t|
      t.references :account, type: :string, null: false, foreign_key: true
      t.references :author, type: :string, null: false, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :body, null: false, default: ""
      t.timestamps
    end

    add_index :posts, [:account_id, :created_at]
  end
end
