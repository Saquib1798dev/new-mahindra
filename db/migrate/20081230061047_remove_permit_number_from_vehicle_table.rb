class RemovePermitNumberFromVehicleTable < ActiveRecord::Migration
  def self.up
    remove_column :vehicles, :permit_number
  end

  def self.down
    add_column :vehicles, :permit_number, :string
  end
end
