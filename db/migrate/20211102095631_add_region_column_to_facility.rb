class AddRegionColumnToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :pickup_region_id, :integer    unless column_exists?(:facilities, :pickup_region_id)
    add_column :facilities, :delivery_region_id, :integer  unless column_exists?(:facilities, :delivery_region_id)
  end

  def self.down
    remove_column :facilities, :pickup_region_id    if column_exists?(:facilities, :pickup_region_id)
    remove_column :facilities, :delivery_region_id  if column_exists?(:facilities, :delivery_region_id)
  end
end
