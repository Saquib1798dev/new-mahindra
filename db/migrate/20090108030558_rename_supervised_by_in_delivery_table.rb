class RenameSupervisedByInDeliveryTable < ActiveRecord::Migration
  def self.up
    rename_column :deliveries, :supervised_by, :supervisor_id
  end

  def self.down
    rename_column :deliveries, :supervisor_id, :supervised_by
  end
end
