class ChangeDecimalPrecisionAndScaleForVolumetricWeightInTransportOrders < ActiveRecord::Migration
  def up
    change_column :transport_orders, :volumetric_weight_input, :decimal, :precision => 12, :scale => 3
  end

  def down
    change_column :transport_orders, :volumetric_weight_input, :decimal, :precision => 10, :scale => 0
  end
end
