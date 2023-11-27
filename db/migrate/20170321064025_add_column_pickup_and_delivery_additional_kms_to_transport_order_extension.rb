class AddColumnPickupAndDeliveryAdditionalKmsToTransportOrderExtension < ActiveRecord::Migration
  def self.up
    add_column :transport_order_extensions, :pickup_additional_kms, :integer
    add_column :transport_order_extensions, :delivery_additional_kms, :integer
  end

  def self.down
   remove_column :transport_order_extensions, :pickup_additional_kms
   remove_column :transport_order_extensions, :delivery_additional_kms
  end
end
