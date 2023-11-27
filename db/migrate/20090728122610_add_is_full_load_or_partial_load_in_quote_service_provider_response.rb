class AddIsFullLoadOrPartialLoadInQuoteServiceProviderResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :is_full_load_response, :boolean
  end

  def self.down
    remove_column :quote_service_provider_responses, :is_full_load_response
  end
end
