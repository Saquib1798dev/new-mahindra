class AddColumnToPackageItem < ActiveRecord::Migration
  def up
  	add_column :package_items, :is_delivered, :boolean, default: false
  	add_column :package_items, :is_damaged, :boolean, default: false
  end

  def down
  	remove_column :package_items, :is_delivered
  	remove_column :package_items, :is_damaged
  end
end
