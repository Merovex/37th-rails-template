class CreatePostFeaturings < ActiveRecord::Migration[8.1]
  def change
    create_table :post_featurings, id: :string do |t|
      t.references :post, type: :string, null: false, foreign_key: true, index: { unique: true }
      t.references :curator, type: :string, null: false, foreign_key: { to_table: :users }
      t.text :reason
      t.timestamps
    end
  end
end
