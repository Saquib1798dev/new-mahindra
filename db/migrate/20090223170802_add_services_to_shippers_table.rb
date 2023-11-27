class AddServicesToShippersTable < ActiveRecord::Migration
  def self.up
    add_column :companies, :shipper_services, :integer, :default => 0
  end

  def self.down
    remove_column :companies, :shipper_services
  end
end
