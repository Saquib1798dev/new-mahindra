class AddColumnVolumeReconcileDetails < ActiveRecord::Migration
  def up
  	add_column :reconcile_details, :volume, :decimal, :precision => 12 , :scale => 3 unless column_exists?(:reconcile_details,:volume)
  	add_column :reconcile_details, :volume_measure, :string, :limit => 15 unless column_exists?(:reconcile_details,:volume_measure)
  end

  def down
  	remove_column :reconcile_details, :volume if column_exists?(:reconcile_details,:volume)
  	remove_column :reconcile_details, :volume_measure if column_exists?(:reconcile_details,:volume_measure)
  end
end
