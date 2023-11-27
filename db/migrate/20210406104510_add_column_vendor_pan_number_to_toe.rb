class AddColumnVendorPanNumberToToe < ActiveRecord::Migration
   def self.up
    add_column :transport_order_extensions, :vendor_pan_number, :string unless column_exists?(:transport_order_extensions, :vendor_pan_number)
  end

  def self.down
    remove_column :transport_order_extensions, :vendor_pan_number if column_exists?(:transport_order_extensions, :vendor_pan_number)
  end
end
