class AddColumnDistDiffBwActAndOrgDelivery < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :delivery_deviation_distance, :decimal, :precision=>12, :scale=>3 unless column_exists?(:transport_order_extensions, :delivery_deviation_distance)
    add_column :transport_order_extensions, :pickup_deviation_distance, :decimal, :precision=>12, :scale=>3 unless column_exists?(:transport_order_extensions, :pickup_deviation_distance)
  end

  def down
    remove_column :transport_order_extensions, :delivery_deviation_distance if column_exists?(:transport_order_extensions, :delivery_deviation_distance)
    remove_column :transport_order_extensions, :pickup_deviation_distance if column_exists?(:transport_order_extensions, :pickup_deviation_distance)
  end
end
