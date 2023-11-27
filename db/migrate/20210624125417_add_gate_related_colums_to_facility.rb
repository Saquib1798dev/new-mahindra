class AddGateRelatedColumsToFacility < ActiveRecord::Migration
  def self.up
    add_column :facilities, :manual_gate_check_in_mandatory, :boolean, :default => false
    add_column :facilities, :manual_gate_check_out_mandatory, :boolean, :default => false
    add_column :facilities, :allow_vehicles_not_assigned_to_trip, :boolean, :default => false
    add_column :facilities, :allow_users_to_reject_gate_check_in, :boolean, :default => false
  end

  def self.down
    remove_column :facilities, :manual_gate_check_in_mandatory
    remove_column :facilities, :manual_gate_check_out_mandatory
    remove_column :facilities, :allow_vehicles_not_assigned_to_trip
    remove_column :facilities, :allow_users_to_reject_gate_check_in
  end
end
