class CreateQuoteResponseLineItems < ActiveRecord::Migration
  def self.up
    create_table :quote_response_line_items do |t|
      t.string :description
      t.float :applicable_tax_rate
      t.integer :units
      t.integer :unit_charge
      t.integer :total_charge

      t.userstamps
      t.timestamps
    end

    remove_column :quote_tenders_responses, :basic_rate
    remove_column :quote_tenders_responses, :demurrage
    remove_column :quote_tenders_responses, :tax_rate
    remove_column :quote_tenders_responses, :insurance_amount
    remove_column :quote_tenders_responses, :is_pickup_included
    remove_column :quote_tenders_responses, :is_delivery_included
    add_column :quote_tenders_responses, :mode_of_transport, :string
    add_column :quote_tenders_responses, :carrier_name, :string
    add_column :quote_tenders_responses, :terms_and_conditions, :string
  end

  def self.down
    drop_table :quote_response_line_items
  end
end
