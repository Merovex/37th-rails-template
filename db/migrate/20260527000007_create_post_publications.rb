class CreatePostPublications < ActiveRecord::Migration[8.1]
  def change
    create_table :post_publications, id: :string do |t|
      t.references :post, type: :string, null: false, foreign_key: true, index: { unique: true }
      t.references :publisher, type: :string, null: false, foreign_key: { to_table: :users }
      t.datetime :published_at, null: false
      t.timestamps
    end
  end
end
