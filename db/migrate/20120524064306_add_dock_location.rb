class AddDockLocation < ActiveRecord::Migration
  def self.up
    add_column :locations,            :is_shipping_dock,         :boolean, :default => false
    add_column :transport_orders,     :receiving_dock_location,  :string,  :limit => 255
    add_column :transport_orders,     :shipping_dock_location,   :string,  :limit => 255
  end

  def self.down
    remove_column :locations,        :is_shipping_dock
    remove_column :transport_orders, :receiving_dock_location
    remove_column :transport_orders, :shipping_dock_location
  end
end
