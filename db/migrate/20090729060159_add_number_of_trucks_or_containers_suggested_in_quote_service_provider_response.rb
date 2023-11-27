class AddNumberOfTrucksOrContainersSuggestedInQuoteServiceProviderResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :number_of_trucks_or_containers_suggested, :integer
  end

  def self.down
    remove_column :quote_service_provider_responses, :number_of_trucks_or_containers_suggested
  end
end
