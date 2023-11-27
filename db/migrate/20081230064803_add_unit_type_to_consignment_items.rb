class AddUnitTypeToConsignmentItems < ActiveRecord::Migration
  def self.up
    add_column :consignment_items, :unit_type, :string
  end

  def self.down
    remove_column :consignment_items, :unit_type
  end
end
