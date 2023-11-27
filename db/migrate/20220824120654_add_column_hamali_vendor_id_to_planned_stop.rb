class AddColumnHamaliVendorIdToPlannedStop < ActiveRecord::Migration
  def up
    add_column :planned_stops, :hamali_vendor_id, :integer, default: nil unless column_exists?(:planned_stops, :hamali_vendor_id)
  end

  def down
    remove_column :planned_stops, :hamali_vendor_id if column_exists?(:planned_stops, :hamali_vendor_id)
  end
end
