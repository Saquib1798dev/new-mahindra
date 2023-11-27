class AddIndexToConsignorAddressIdAndConsigneeAddressIdInTransportOrder < ActiveRecord::Migration
  def self.up
  	add_index :transport_orders, :consignor_address_id
  	add_index :transport_orders, :consignee_address_id
  end

  def self.down
  	add_index :transport_orders, :consignor_address_id
  	add_index :transport_orders, :consignee_address_id
  end
end
