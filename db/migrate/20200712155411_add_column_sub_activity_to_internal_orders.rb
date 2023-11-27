class AddColumnSubActivityToInternalOrders < ActiveRecord::Migration
 def up
	add_column :internal_orders, :sub_activity, :string  unless column_exists?(:internal_orders,:sub_activity)
 end

 def down
	remove_column :internal_orders, :sub_activity if column_exists?(:internal_orders,:sub_activity)
 end
end

