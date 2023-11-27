class RationalizeIndexesInRequestsResponses < ActiveRecord::Migration
  def self.up
    add_index :requests, [:status, :requester_id]
    add_index :requests, [:status, :consignor_company_id]
    add_index :requests, [:status, :consignee_company_id]
    add_index :requests, [:invoice_number]

    remove_index :requests, :creator_shipper_facility_id
    remove_index :requests, :destination_facility_id
    remove_index :requests, :name => :index_quotes_on_saved_by_id_and_is_booked
    remove_index :requests, :is_booked
    remove_index :requests, :origin_facility_id
    remove_index :requests, :type
    remove_index :requests, :name => :index_quotes_on_shipper_id_and_is_rfq


    add_index :responses, [:status, :mediator_id]
    add_index :responses, [:status, :service_provider_id]

    remove_index :responses, :is_booked
    remove_index :responses, :type
    remove_index :responses, :service_provider_id
    remove_index :responses, :serving_facility_id

    add_index :transport_orders, [:state, :shipper_id]
    add_index :transport_orders, [:state, :service_provider_id]
    add_index :transport_orders, [:state, :mediator_id]
    add_index :transport_orders, [:state, :consignor_company_id]
    add_index :transport_orders, [:state, :consignee_company_id]
    add_index :transport_orders, [:invoice_number]

    remove_index "transport_orders", :consignee_address_id
    remove_index "transport_orders", :consignor_address_id
    remove_index "transport_orders", :mediator_id
    remove_index "transport_orders", :service_provider_id
    remove_index "transport_orders", :serving_facility_at_destination_id
    remove_index "transport_orders", :serving_facility_at_origin_id
    remove_index "transport_orders", :shipper_id
    remove_index "transport_orders", :type

    remove_index :manifests, [:service_provider_id, :status]
    add_index    :manifests, [:status, :service_provider_id]

  end

  def self.down
    remove_index :requests, [:status, :requester_id]
    remove_index :requests, [:status, :consignor_company_id]
    remove_index :requests, [:status, :consignee_company_id]
    remove_index :requests, [:invoice_number]

    remove_index :responses, [:status, :mediator_id]
    remove_index :responses, [:status, :service_provider_id]

    remove_index :transport_orders, [:state, :shipper_id]
    remove_index :transport_orders, [:state, :service_provider_id]
    remove_index :transport_orders, [:state, :mediator_id]
    remove_index :transport_orders, [:state, :consignor_company_id]
    remove_index :transport_orders, [:state, :consignee_company_id]
    remove_index :transport_orders, [:invoice_number]

    remove_index :manifests, [:status, :service_provider_id]
  end
end
