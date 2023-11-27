class AddCurrencyToLineItems < ActiveRecord::Migration
  def self.up
    add_column :quote_response_line_items, :currency, :string, :limit => 20, :default => "INR"
    add_column :quote_tt_response_line_items, :currency, :string, :limit => 20, :default => "INR"
  end

  def self.down
    remove_column :quote_response_line_items, :currency
    remove_column :quote_tt_response_line_items, :currency
  end
end
