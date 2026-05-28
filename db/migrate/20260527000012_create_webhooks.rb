class CreateWebhooks < ActiveRecord::Migration[8.1]
  def change
    create_table :webhooks, id: :string do |t|
      t.references :account, type: :string, null: false, foreign_key: true
      t.string :url, null: false
      t.string :secret, null: false
      t.string :event_types, null: false, default: ""
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    create_table :webhook_deliveries, id: :string do |t|
      t.references :webhook, type: :string, null: false, foreign_key: true
      t.string :event_type, null: false
      t.json :payload, null: false
      t.integer :status, null: false, default: 0
      t.integer :response_code
      t.text :error_message
      t.datetime :delivered_at
      t.timestamps
    end
  end
end
