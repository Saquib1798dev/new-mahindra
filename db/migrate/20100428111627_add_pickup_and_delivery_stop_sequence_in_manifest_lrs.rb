class AddPickupAndDeliveryStopSequenceInManifestLrs < ActiveRecord::Migration
  def self.up
    add_column :manifest_lrs, :pickup_stop_sequence, :integer
    add_column :manifest_lrs, :drop_stop_sequence,   :integer
  end

  def self.down
    remove_column :manifest_lrs, :pickup_stop_sequence
    remove_column :manifest_lrs, :drop_stop_sequence
  end
end
