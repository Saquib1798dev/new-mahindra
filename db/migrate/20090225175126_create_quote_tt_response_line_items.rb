class CreateQuoteTtResponseLineItems < ActiveRecord::Migration
  def self.up
    create_table :quote_tt_response_line_items do |t|
      t.string   "description"
      t.float    "applicable_tax_rate"
      t.integer  "units"
      t.integer  "unit_charge"
      t.integer  "total_charge"
      t.integer  "quote_response_line_item_id"
      t.integer  "quote_tt_response_id"

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :quote_tt_response_line_items
  end
end
