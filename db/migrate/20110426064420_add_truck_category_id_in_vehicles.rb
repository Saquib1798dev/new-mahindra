class AddTruckCategoryIdInVehicles < ActiveRecord::Migration
  def self.up
    add_column :vehicles, :truck_category_id, :integer
  end

  def self.down
    remove_column :vehicles, :truck_category_id
  end
end
