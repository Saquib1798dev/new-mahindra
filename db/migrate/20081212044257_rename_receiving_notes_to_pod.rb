class RenameReceivingNotesToPod < ActiveRecord::Migration
  def self.up
    remove_column :receiving_notes, :pod_id
    rename_table :receiving_notes, :pods
  end

  def self.down
    rename_table :pods, :receiving_notes
    add_column :receiving_notes, :pod_id, :integer
  end
end
