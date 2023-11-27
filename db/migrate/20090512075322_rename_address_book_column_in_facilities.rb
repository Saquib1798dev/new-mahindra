class RenameAddressBookColumnInFacilities < ActiveRecord::Migration
  def self.up
    rename_column :facilities, :nearest_airport, :nearest_airport_id
  end

  def self.down
    rename_column :facilities, :nearest_airport_id, :nearest_airport
  end
end
