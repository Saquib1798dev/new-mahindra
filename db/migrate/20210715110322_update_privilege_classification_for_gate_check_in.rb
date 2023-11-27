class UpdatePrivilegeClassificationForGateCheckIn < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: "can_record_gate_check_in", description: "Can Record Gate Check In", privilege_classification: "Vehicles").last
    cp.update_attributes!(privilege_classification: "Mobile - Browser" ) if cp.present?
  end 

  def down
  end
end
