class CreateQuoteResponses < ActiveRecord::Migration
  def self.up
    create_table :quote_responses do |t|
      t.integer :quote_id
      t.integer :service_provider_id
      t.float :basic_rate
      t.float :demurrage
      t.float :tax_rate
      t.float :insurance_amount
      t.float :total
      t.datetime :pickup_at
      t.datetime :delivery_at
      t.boolean :is_pickup_included
      t.boolean :is_delivery_included
      t.string :status

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :quote_responses
  end
end
