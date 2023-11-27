class AddCreatorShipperFacilityInLr < ActiveRecord::Migration
  def self.up
    add_column :lrs, :creator_shipper_facility_id, :integer
  end

  def self.down
    remove_column :lrs, :creator_shipper_facility_id
  end
end
