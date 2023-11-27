class AddStiToQuoteServiceProviderResponse < ActiveRecord::Migration
  def self.up
    rename_table :quote_service_provider_responses, :responses
    add_column   :responses, :type, :string, :limit => 30
    Response.update_all(:type => 'QuoteServiceProviderResponse')
    rename_column :responses, :quote_id, :request_id
    rename_column :quote_response_line_items, :quote_service_provider_response_id, :response_id
  end

  def self.down
    rename_column :quote_response_line_items, :response_id, :quote_service_provider_response_id
    rename_column :responses, :request_id, :quote_id
    remove_column :responses, :type
    rename_table  :responses, :quote_service_provider_responses
  end
end
