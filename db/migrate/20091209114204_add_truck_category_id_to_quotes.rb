class AddTruckCategoryIdToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :truck_category_id, :integer
  end

  def self.down
    remove_column :quotes, :truck_category_id
  end
end
