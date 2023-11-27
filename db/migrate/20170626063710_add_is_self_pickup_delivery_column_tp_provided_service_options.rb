class AddIsSelfPickupDeliveryColumnTpProvidedServiceOptions < ActiveRecord::Migration
  def self.up
    add_column :provided_service_options, :is_self_pickup, :boolean, :default => false
  end

  def down
    remove_column :provided_service_options, :is_self_pickup
  end
end
