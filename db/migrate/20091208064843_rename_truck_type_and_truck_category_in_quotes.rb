class RenameTruckTypeAndTruckCategoryInQuotes < ActiveRecord::Migration
  def self.up
    rename_column :quotes, :truck_type, :truck_size
    rename_column :quotes, :truck_category, :truck_type
  end

  def self.down
    rename_column :quotes, :truck_type, :truck_category
    rename_column :quotes, :truck_size, :truck_type
  end
end
