class AddPrivilegeToGateCheckIn < ActiveRecord::Migration
   def up
     CompanyPrivilege.create(name: "can_record_gate_check_in", description: "Can Record Gate Check In", privilege_classification: "Vehicles") unless CompanyPrivilege.where(name: "can_record_gate_check_in", description: "Can Record Gate Check In", privilege_classification: "Vehicles").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_record_gate_check_in", description: "Can Record Gate Check In", privilege_classification: "Vehicles")
    cp.map(&:destroy) if cp.present?
  end
end
