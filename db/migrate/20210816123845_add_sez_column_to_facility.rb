class AddSezColumnToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :is_sez, :boolean, :default => false unless column_exists?(:facilities, :is_sez)
  end

  def self.down
    remove_column :facilities, :is_sez if column_exists?(:facilities, :is_sez)
  end
end
