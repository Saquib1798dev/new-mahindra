class CostAllocationNewFields < ActiveRecord::Migration
  def up
    add_column :transport_order_cost_revenues, :is_feeder, :boolean unless column_exists?(:transport_order_cost_revenues, :is_feeder)
    add_column :transport_order_cost_revenues, :is_service, :boolean unless column_exists?(:transport_order_cost_revenues, :is_service)
  end

  def down
    remove_column :transport_order_cost_revenues, :is_feeder if column_exists?(:transport_order_cost_revenues, :is_feeder)
    remove_column :transport_order_cost_revenues, :is_service if column_exists?(:transport_order_cost_revenues, :is_service)
  end
end
