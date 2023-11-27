class RenameQuoteResponseLineItemsToResponseLineItems < ActiveRecord::Migration
  def self.up
    rename_table :quote_response_line_items, :response_line_items
  end

  def self.down
    rename_table :response_line_items, :quote_response_line_items
  end
end
