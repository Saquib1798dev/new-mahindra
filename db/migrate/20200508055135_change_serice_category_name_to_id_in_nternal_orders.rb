class ChangeSericeCategoryNameToIdInNternalOrders < ActiveRecord::Migration
  def up
  	remove_column :internal_orders, :service_category_name
  	add_column :internal_orders, :service_category_id, :integer
  end

  def down
  	remove_column :internal_orders, :service_category_id
  	add_column :internal_orders, :service_category_name, :string
  end
end
