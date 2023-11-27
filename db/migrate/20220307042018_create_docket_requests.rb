class CreateDocketRequests < ActiveRecord::Migration
  def self.up
    create_table :docket_requests do |t|
      t.integer :requester_id
      t.integer :service_provider_id
      t.integer :range_id
      t.integer :requested_count
      t.integer :shipper_id
      t.integer :pickup_branch_id
      t.integer :provided_service_id
      t.integer :consignor_facility_id
      t.string  :first_no_in_range
      t.string  :last_no_in_range
      t.string  :consignment_type
      t.text    :input_params
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :docket_requests
  end
end

