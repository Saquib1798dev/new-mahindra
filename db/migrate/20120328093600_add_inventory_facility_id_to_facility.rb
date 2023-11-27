class AddInventoryFacilityIdToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :inventory_facility_id, :integer
  end

  def self.down
    remove_column :facilities, :inventory_facility_id
  end
end
