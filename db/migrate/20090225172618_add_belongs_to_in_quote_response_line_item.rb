class AddBelongsToInQuoteResponseLineItem < ActiveRecord::Migration
  def self.up
    add_column :quote_response_line_items, :quote_tenders_response_id, :integer
  end

  def self.down
    remove_column :quote_response_line_items, :quote_tenders_response_id
  end
end
