class AddReturnFacilityIdColumnToTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :return_facility_id, :integer unless column_exists?(:transport_order_extensions, :return_facility_id)
  end

  def down
    remove_column :transport_order_extensions, :return_facility_id if column_exists?(:transport_order_extensions, :return_facility_id)
  end
end
