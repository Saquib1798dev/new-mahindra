class AddVolumeMeasureToTransportOrder < ActiveRecord::Migration
  def self.up
  	change_column :requests, :volume, :decimal, :precision => 12, :scale => 3
    add_column :transport_orders, :volume_measure, :string, :limit => "10"
  end

  def self.down
    change_column :requests, :volume, :string
    remove_column :transport_orders, :volume_measure
  end
end
