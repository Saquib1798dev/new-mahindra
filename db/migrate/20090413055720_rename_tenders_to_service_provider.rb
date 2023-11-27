class RenameTendersToServiceProvider < ActiveRecord::Migration
  def self.up
    rename_column :quote_response_line_items, :quote_tenders_response_id, :quote_service_provider_response_id
    rename_column :quote_tt_responses, :quote_tenders_response_id, :quote_service_provider_response_id
  end

  def self.down
    rename_column :quote_response_line_items,  :quote_service_provider_response_id, :quote_tenders_response_id
    rename_column :quote_tt_responses,  :quote_service_provider_response_id, :quote_tenders_response_id
  end
end
