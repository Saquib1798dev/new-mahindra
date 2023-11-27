class AddVolumeUpdateManualFlag < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :volume_updated_manually, :boolean
  end

  def down
  	remove_column :transport_order_extensions, :volume_updated_manually
  end
end
