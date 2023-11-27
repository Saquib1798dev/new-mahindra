class AddSlotToLane < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :appointment_slot_id, :integer unless column_exists?(:coordinate_pairs, :appointment_slot_id)
  end

  def self.down
    remove_column :coordinate_pairs, :appointment_slot_id, :integer if column_exists?(:coordinate_pairs, :appointment_slot_id)
  end
end
