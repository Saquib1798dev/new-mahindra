class ChangeDecimalPrecisionAndScaleForPercentageInTransportOrderCostRevenue < ActiveRecord::Migration
  def up
  	change_column :transport_order_cost_revenues, :cost_percentage, :decimal, :precision => 12, :scale => 3
  	change_column :transport_order_cost_revenues, :revenue_percentage, :decimal, :precision => 12, :scale => 3
  end

  def down
  	change_column :transport_order_cost_revenues, :cost_percentage, :decimal, :precision => 10, :scale => 0
  	change_column :transport_order_cost_revenues, :revenue_percentage, :decimal, :precision => 10, :scale => 0
  end
end
