class AddSimBasedColumnToGpsDevice < ActiveRecord::Migration
  def self.up
    add_column :gps_devices, :sim_based, :boolean, :default => false
  end

  def self.down
    remove_column :gps_devices, :sim_based
  end
end