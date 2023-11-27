class CreateQuoteServiceProviderResponses < ActiveRecord::Migration
  def self.up
    rename_table :quote_tenders_responses, :quote_service_provider_responses
  end

  def self.down
    rename_table :quote_service_provider_responses, :quote_tenders_responses
  end
end
