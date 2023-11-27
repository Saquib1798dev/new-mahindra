class IncreateAddressLineLength < ActiveRecord::Migration
  def self.up
    change_column :facilities, :address_line1, :string, :limit => 255
    change_column :facilities, :address_line2, :string, :limit => 255
    change_column :facilities, :address_line3, :string, :limit => 255


    change_column :transport_orders, :consignor_address_line1, :string, :limit => 255
    change_column :transport_orders, :consignor_address_line2, :string, :limit => 255
    change_column :transport_orders, :consignor_address_line3, :string, :limit => 255

    change_column :transport_orders, :consignee_address_line1, :string, :limit => 255
    change_column :transport_orders, :consignee_address_line2, :string, :limit => 255
    change_column :transport_orders, :consignee_address_line3, :string, :limit => 255
  end

  def self.down
  end
end
