class AddChallanRelatedColumnsToTransportOrder < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :fleet_owner, :string, :limit => 50
    add_column :transport_orders, :fleet_owner_contact, :string, :limit => 100
    add_column :transport_orders, :number_of_stops,  :integer
    add_column :transport_orders, :number_of_packages,  :integer
    add_column :vehicles, :insurance_with, :string, :limit => 60
    add_column :vehicles, :engine_number, :string, :limit => 25
    add_column :transport_orders, :dispatch_date, :datetime
    add_column :transport_orders, :due_date,      :datetime
    rename_column :transport_orders, :quote_id, :request_id
    rename_column :transport_orders, :quote_service_provider_response_id, :response_id
    # add_column :transport_orders, :truck_charges, :float
    # add_column :transport_orders, :advance_payable,:float
    # add_column :transport_orders, :balance_payable,:float

  end

  def self.down
    remove_column :transport_orders, :fleet_owner
    remove_column :transport_orders, :fleet_owner_contact
    remove_column :transport_orders, :number_of_stops
    remove_column :transport_orders, :number_of_packages
    remove_column :vehicles, :insurance_with
    remove_column :vehicles, :engine_number
    remove_column :transport_orders, :dispatch_date
    remove_column :transport_orders, :due_date
    rename_column :transport_orders, :request_id, :quote_id
    rename_column :transport_orders, :response_id, :quote_service_provider_response_id
    # remove_column :transport_orders, :truck_charges
    # remove_column :transport_orders, :advance_payable
    # remove_column :transport_orders, :balance_payable

  end
end
