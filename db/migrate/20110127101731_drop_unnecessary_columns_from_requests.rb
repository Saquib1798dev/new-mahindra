class DropUnnecessaryColumnsFromRequests < ActiveRecord::Migration
  def self.up
    remove_column :requests, :is_rfq
    remove_column :requests, :is_rfp
    remove_column :requests, :truck_size
    remove_column :requests, :truck_type
    remove_column :requests, :is_submitted
    remove_column :requests, :pickup_pin_code_id
    remove_column :requests, :drop_pin_code_id
    remove_column :requests, :saved_by_id
    remove_column :requests, :is_consignment_insured
    remove_column :requests, :is_insurance_required
    remove_column :requests, :is_at_shipper_risk
    remove_column :requests, :is_gps_tracking_required
    remove_column :requests, :product_category

    TruckCategory.set_name_for_all
    request_ids = Request.all.select { |r| r.mode != Request::ROAD  }.map(&:id)
    Request.update_all({:mode => Request::ROAD}, {:id => request_ids })
  end

  def self.down
    add_column :requests, :product_category, :string
    add_column :requests, :is_gps_tracking_required, :boolean, :default => false
    add_column :requests, :is_at_shipper_risk, :boolean, :default => true
    add_column :requests, :is_insurance_required, :boolean, :default => false
    add_column :requests, :is_consignment_insured, :boolean, :default => false
    add_column :requests, :saved_by_id, :integer
    add_column :requests, :pickup_pin_code_id, :integer
    add_column :requests, :drop_pin_code_id, :integer
    add_column :requests, :is_submitted, :boolean, :default => true
    add_column :requests, :truck_type,   :string,  :limit => 20
    add_column :requests, :truck_size,   :string,  :limit => 20
    add_column :requests, :is_rfp,       :boolean, :default => false
    add_column :requests, :is_rfq,       :boolean, :default => true
  end
end
