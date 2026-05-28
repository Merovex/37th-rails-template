class CreatePostArchivals < ActiveRecord::Migration[8.1]
  def change
    create_table :post_archivals, id: :string do |t|
      t.references :post, type: :string, null: false, foreign_key: true, index: { unique: true }
      t.references :archiver, type: :string, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end
  end
end
