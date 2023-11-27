class AddIndexToCreatorShipperFacilityId < ActiveRecord::Migration
  def up
    add_index(:requests, [:creator_shipper_facility_id]) unless index_exists?(:requests, [:creator_shipper_facility_id])
  end

  def down
    remove_index(:requests, [:creator_shipper_facility_id]) if index_exists?(:requests, [:creator_shipper_facility_id])
  end
end
