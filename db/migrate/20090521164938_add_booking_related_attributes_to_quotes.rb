class AddBookingRelatedAttributesToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :consignor_company_id, :integer
    add_column :quotes, :consignor_company_name, :integer
    add_column :quotes, :consignee_company_id, :integer
    add_column :quotes, :consignee_name, :string
    add_column :quotes, :origin, :string
    add_column :quotes, :destination, :string

    add_column :quote_service_provider_responses, :is_booked, :boolean, :default => false
    add_column :quote_service_provider_responses, :transit_time, :string
    add_column :quote_service_provider_responses, :number_of_stops, :string
    add_column :quote_service_provider_responses, :routing_information, :string

  end

  def self.down
    remove_column :quotes, :consignor_company_id
    remove_column :quotes, :consignor_company_name
    remove_column :quotes, :consignee_company_id
    remove_column :quotes, :consignee_name
    remove_column :quotes, :origin
    remove_column :quotes, :destination

    remove_column :quote_service_provider_responses, :is_booked
    remove_column :quote_service_provider_responses, :transit_time
    remove_column :quote_service_provider_responses, :number_of_stops
    remove_column :quote_service_provider_responses, :routing_information
  end
end
