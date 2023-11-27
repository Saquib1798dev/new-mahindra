class AddOriginDestinationToAddressBook < ActiveRecord::Migration
  def self.up
    add_column :facilities, :is_ship_to_address, :boolean, :default => false
    add_column :facilities, :is_ship_from_address, :boolean, :default => false
  end

  def self.down
    remove_column :facilities, :is_ship_to_address
    remove_column :facilities, :is_ship_from_address
  end
end
