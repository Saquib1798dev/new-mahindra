class AddActiveFlagToCompaniesTable < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_active, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :is_active
  end
end
