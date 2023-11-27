class AddVolumetricWeightInTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :volume, :float
    add_column :transport_orders, :weight_per_cft, :float
  end

  def self.down
    remove_column :transport_orders, :volume
    remove_column :transport_orders, :weight_per_cft
  end
end
