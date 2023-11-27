class AddTransShipmentFlagInFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :is_trans_shipment_facility, :boolean, :default => false
  end

  def self.down
    remove_column :facilities, :is_trans_shipment_facility
  end
end
