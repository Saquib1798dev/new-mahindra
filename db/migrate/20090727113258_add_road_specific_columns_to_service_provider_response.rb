class AddRoadSpecificColumnsToServiceProviderResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :type_of_truck_or_container, :string
    add_column :quote_service_provider_responses, :free_detension_time, :string
    add_column :quote_service_provider_responses, :detension_charge, :string, :limit => 100
    add_column :quote_service_provider_responses, :is_transhipment_with_other_consignment, :boolean, :default => false
    add_column :quote_service_provider_responses, :is_exclusive_of_hamali_charges, :boolean, :default => true
    add_column :quote_service_provider_responses, :fohv_percentage, :float
    add_column :quote_service_provider_responses, :expires_at, :datetime
  end

  def self.down
    remove_column :quote_service_provider_responses, :type_of_truck_or_container
    remove_column :quote_service_provider_responses, :free_detension_time
    remove_column :quote_service_provider_responses, :detension_charge
    remove_column :quote_service_provider_responses, :is_transhipment_with_other_consignment
    remove_column :quote_service_provider_responses, :is_exclusive_of_hamali_charges
    remove_column :quote_service_provider_responses, :fohv_percentage
    remove_column :quote_service_provider_responses, :expires_at
  end
end
