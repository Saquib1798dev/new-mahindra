class AddMissingIndexesForTurboForm < ActiveRecord::Migration
  def up
    add_index :facilities, ["inventory_facility_id"], name: "idx_facilities_on_inv_facility"
  end

  def down
    remove_index :facilities, name: "idx_facilities_on_inv_facility"
  end
end
