class AddVolumetricWeightToConsignments < ActiveRecord::Migration
  def change
    add_column :transport_orders, :volumetric_weight_input, :decimal
    add_column :transport_orders, :volumetric_weight_input_measure, :string
  end
end
