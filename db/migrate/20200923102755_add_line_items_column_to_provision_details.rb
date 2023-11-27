class AddLineItemsColumnToProvisionDetails < ActiveRecord::Migration
  def up
  	add_column :provision_details, :line_items, :text unless column_exists?(:provision_details, :line_items)
  end

  def down
  	remove_column :provision_details, :line_items if column_exists?(:provision_details, :line_items)
  end
end
