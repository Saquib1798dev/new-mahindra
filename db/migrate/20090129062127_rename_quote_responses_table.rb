class RenameQuoteResponsesTable < ActiveRecord::Migration
  def self.up
    rename_table :quote_responses, :quote_tenders_responses
  end

  def self.down
    rename_table :quote_tenders_responses, :quote_responses
  end
end
