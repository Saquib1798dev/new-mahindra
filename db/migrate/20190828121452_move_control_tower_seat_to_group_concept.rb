class MoveControlTowerSeatToGroupConcept < ActiveRecord::Migration
  def self.up
  	Ct::OperatorAssignment.all.each do |ct_o|
  		group_id = Ct::Shift.find_by_id(ct_o.shift_id).seat_assignments.last.group_id
  		ct_o.update_attribute(:seat_id, group_id)
  	end
    if column_exists?(:ct_operator_assignments, :seat_id)
      remove_index "ct_operator_assignments", ["shift_id", "seat_id"]
  	  rename_column :ct_operator_assignments, :seat_id, :group_id
      add_index "ct_operator_assignments", ["shift_id", "group_id"]
    end
  end

  def self.down
  	Ct::OperatorAssignment.all.each do |ct_o|
  		seat_id = Ct::Shift.find_by_id(ct_o.shift_id).seat_assignments.last.seat_id
  		ct_o.update_attribute(:group_id, seat_id)
  	end
    if column_exists?(:ct_operator_assignments, :group_id)
      remove_index "ct_operator_assignments", ["shift_id", "group_id"]
  	  rename_column :ct_operator_assignments, :group_id, :seat_id
      add_index "ct_operator_assignments", ["shift_id", "seat_id"]
    end
  end
end
