class AddDeliveryBranchInResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :delivery_facility_id, :integer
  end

  def self.down
    remove_column :quote_service_provider_responses, :delivery_facility_id
  end
end
