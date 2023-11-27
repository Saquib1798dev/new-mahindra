class AddFacilityToQuotesAndQuoteServiceProviderResponses < ActiveRecord::Migration
  def self.up
    add_column :quotes, :creator_shipper_facility_id, :integer
    add_column :quote_service_provider_responses, :serving_facility_id, :integer
  end

  def self.down
    remove_column :quotes, :creator_shipper_facility_id
    remove_column :quote_service_provider_responses, :serving_facility_id
  end
end
