class RemoveUnusedColumnsFromQuoteAndQuoteServiceProviderResponse < ActiveRecord::Migration
  def self.up
    remove_column :quote_service_provider_responses, :carrier_name
    remove_column :quote_service_provider_responses, :total_currency
    remove_column :quote_service_provider_responses, :total2_currency
    remove_column :quote_service_provider_responses, :total2
    remove_column :quote_service_provider_responses, :is_response_in_two_currencies
    remove_column :quote_service_provider_responses, :shipx_commission_in_currency2

    remove_column :quote_service_provider_responses, :quote_tt_response_id

    rename_column :quote_service_provider_responses, :type_of_truck_or_container, :type_of_truck
    rename_column :quote_service_provider_responses, :number_of_trucks_or_containers_suggested, :number_of_trucks_suggested


    remove_column :quotes, :is_domestic
    remove_column :quotes, :origin_airport_id
    remove_column :quotes, :destination_airport_id
    remove_column :quotes, :cargo_class
    remove_column :quotes, :is_custom_clearance_required
    remove_column :quotes, :ready_for_sea_shipping_in

    rename_column :quotes, :truck_or_container_type, :truck_type
    rename_column :quotes, :truck_or_container_category, :truck_category
  end

  def self.down
  end
end
