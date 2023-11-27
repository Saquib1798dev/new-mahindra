class AddIndicesForConsignmentsAndManifests < ActiveRecord::Migration
  def self.up
    add_index :states, [:name]
    add_index :company_relationships, [:customer_id]
    add_index :company_relationships, [:vendor_id]
    add_index :companies, [:name]

    add_index :facilities_users, [:facility_id, :user_id]
    add_index :facilities, [:id]
    add_index :users, [:id]

    add_index :requests, [:origin_facility_id]
    add_index :requests, [:destination_facility_id]
    add_index :requests, [:creator_shipper_facility_id]
    add_index :requests, [:requestable_id, :requestable_type]
    add_index :requests, [:type]
    add_index :requests, [:is_booked]

    add_index :responses, [:serving_facility_id]
    add_index :responses, [:service_provider_id]
    add_index :responses, [:type]
    add_index :responses, [:is_booked]

    add_index :response_line_items, [:response_id]

    add_index :transport_orders, [:shipper_id]
    add_index :transport_orders, [:request_id]
    add_index :transport_orders, [:serving_facility_at_origin_id]
    add_index :transport_orders, [:serving_facility_at_destination_id]
    add_index :transport_orders, [:consignor_address_id]
    add_index :transport_orders, [:consignee_address_id]
    add_index :transport_orders, [:type]

    add_index :events, [:eventable_id, :eventable_type]
    add_index :vehicles, [:id]
    add_index :vehicles, [:registration_number]
    add_index :drivers,  [:id]
    add_index :drivers,  [:name]

    add_index :roles, [:user_id]

    add_index :provided_service_options, [:id]
    add_index :service_options, [:id]
    add_index :services, [:id]

    add_index :manifest_lrs, [:manifest_id, :lr_id]
    add_index :manifest_lrs, [:manifest_id]
    add_index :manifest_lrs, [:lr_id]

    add_index :manifests, [:service_provider_id, :status]
    add_index :products, [:shipper_id]
  end

  def self.down
    remove_index :states, [:name]
    remove_index :company_relationships, [:customer_id]
    remove_index :company_relationships, [:vendor_id]
    remove_index :companies, [:name]

    remove_index :facilities_users, [:facility_id, :user_id]
    remove_index :facilities, [:id]
    remove_index :users, [:id]

    remove_index :requests, [:origin_facility_id]
    remove_index :requests, [:destination_facility_id]
    remove_index :requests, [:creator_shipper_facility_id]
    remove_index :requests, [:requestable_id, :requestable_type]
    remove_index :requests, [:type]
    remove_index :requests, [:is_booked]

    remove_index :responses, [:serving_facility_id]
    remove_index :responses, [:service_provider_id]
    remove_index :responses, [:type]
    remove_index :responses, [:is_booked]

    remove_index :response_line_items, [:response_id]

    remove_index :transport_orders, [:shipper_id]
    remove_index :transport_orders, [:request_id]
    remove_index :transport_orders, [:serving_facility_at_origin_id]
    remove_index :transport_orders, [:serving_facility_at_destination_id]
    remove_index :transport_orders, [:consignor_address_id]
    remove_index :transport_orders, [:consignee_address_id]
    remove_index :transport_orders, [:type]

    remove_index :events, [:eventable_id, :eventable_type]
    remove_index :vehicles, [:id]
    remove_index :vehicles, [:registration_number]
    remove_index :drivers,  [:id]
    remove_index :drivers,  [:name]

    remove_index :roles, [:user_id]

    remove_index :provided_service_options, [:id]
    remove_index :service_options, [:id]
    remove_index :services, [:id]

    remove_index :manifest_lrs, [:manifest_id, :lr_id]
    remove_index :manifest_lrs, [:manifest_id]
    remove_index :manifest_lrs, [:lr_id]

    remove_index :manifests, [:service_provider_id, :status]
    remove_index :products, [:shipper_id]
  end
end
