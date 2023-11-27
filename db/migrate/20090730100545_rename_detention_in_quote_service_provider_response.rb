class RenameDetentionInQuoteServiceProviderResponse < ActiveRecord::Migration
  def self.up
    rename_column :quote_service_provider_responses, :detension_charge, :detention_charge
    rename_column :quote_service_provider_responses, :free_detension_time, :free_detention_time
  end

  def self.down
  end
end
