class AddProfileFlagsInCompanies < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_mediator, :boolean, :default => false
    add_column :companies, :is_transporter, :boolean, :default => false
    add_column :companies, :is_fleet_owner, :boolean, :default => false
    add_column :companies, :is_broker, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :is_mediator
    remove_column :companies, :is_transporter
    remove_column :companies, :is_fleet_owner
    remove_column :companies, :is_broker
  end
end
