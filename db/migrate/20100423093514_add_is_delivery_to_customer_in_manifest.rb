class AddIsDeliveryToCustomerInManifest < ActiveRecord::Migration
  def self.up
    add_column :manifests, :is_delivery_to_customer, :boolean, :default => false
  end

  def self.down
    remove_column :manifests, :is_delivery_to_customer
  end
end
