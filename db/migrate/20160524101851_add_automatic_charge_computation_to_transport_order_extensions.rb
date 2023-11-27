class AddAutomaticChargeComputationToTransportOrderExtensions < ActiveRecord::Migration
  def change
    add_column :transport_order_extensions, :compute_charges, :boolean, default: true
  end
end
