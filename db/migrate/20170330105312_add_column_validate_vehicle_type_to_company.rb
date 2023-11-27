class AddColumnValidateVehicleTypeToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :validate_vehicle_type, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :validate_vehicle_type 
  end
end
