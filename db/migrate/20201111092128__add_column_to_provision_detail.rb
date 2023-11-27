class AddColumnToProvisionDetail < ActiveRecord::Migration
  def up
  	add_column :provision_details, :internal_order_number, :integer unless column_exists?(:provision_details,:internal_order_number)
  end

  def down
  	remove_column :provision_details, :internal_order_number if column_exists?(:provision_details,:internal_order_number)
  end
end
