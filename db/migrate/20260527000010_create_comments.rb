class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments, id: :string do |t|
      t.references :post, type: :string, null: false, foreign_key: true
      t.references :author, type: :string, null: false, foreign_key: { to_table: :users }
      t.text :body, null: false
      t.timestamps
    end

    add_index :comments, [:post_id, :created_at]
  end
end
